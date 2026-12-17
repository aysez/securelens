pragma solidity ^0.8.20;

contract OddsAndEvens {
    struct Player {
        address addr;
        bytes32 commitment;
        uint256 number;
        bool revealed;
    }

    Player[2] public players;

    uint8 public tot;
    address public immutable owner;

    uint256 public constant BET = 1 ether;
    uint256 public constant PRIZE = 1.8 ether;
    uint256 public constant FEE = 0.2 ether;
    uint256 public constant TIMEOUT = 1 days;

    uint256 public deadline;
    uint256 public profit;
    uint256 public round;

    mapping(address => uint256) public pendingWithdrawals;

    constructor() {
        owner = msg.sender;
    }

    // Generate the commitment off-chain using a fresh,
    // cryptographically random bytes32 salt:
    //
    // keccak256(abi.encode(
    //     address(this),
    //     block.chainid,
    //     round,
    //     msg.sender,
    //     number,
    //     salt
    // ))
    function play(bytes32 commitment) external payable {
        require(msg.value == BET, "Incorrect bet");
        require(tot < 2, "Round full");
        require(commitment != bytes32(0), "Invalid commitment");

        if (tot == 1) {
            require(block.timestamp < deadline, "Round expired");
            require(
                players[0].addr != msg.sender,
                "Already registered"
            );
        }

        players[tot] = Player({
            addr: msg.sender,
            commitment: commitment,
            number: 0,
            revealed: false
        });

        tot++;

        // Start a fresh reveal window when both players commit.
        deadline = block.timestamp + TIMEOUT;
    }

    function reveal(uint256 number, bytes32 salt) external {
        require(tot == 2, "Waiting for players");
        require(block.timestamp < deadline, "Reveal expired");

        uint256 index;

        if (players[0].addr == msg.sender) {
            index = 0;
        } else {
            require(players[1].addr == msg.sender, "Not a player");
            index = 1;
        }

        Player storage player = players[index];

        require(!player.revealed, "Already revealed");

        bytes32 expectedCommitment = keccak256(
            abi.encode(
                address(this),
                block.chainid,
                round,
                msg.sender,
                number,
                salt
            )
        );

        require(
            player.commitment == expectedCommitment,
            "Invalid reveal"
        );

        player.number = number;
        player.revealed = true;

        if (players[0].revealed && players[1].revealed) {
            andTheWinnerIs();
        }
    }

    function andTheWinnerIs() private {
        // Equal parity produces an even sum without risking overflow.
        uint256 winnerIndex =
            (players[0].number % 2 == players[1].number % 2)
                ? 0
                : 1;

        pendingWithdrawals[players[winnerIndex].addr] += PRIZE;
        profit += FEE;

        resetRound();
    }

    function resolveTimeout() external {
        require(tot > 0, "No active round");
        require(block.timestamp >= deadline, "Too early");

        if (tot == 1) {
            // Refund an unmatched player.
            pendingWithdrawals[players[0].addr] += BET;
        } else if (players[0].revealed || players[1].revealed) {
            // A player who fails to reveal forfeits the round
            // when the other player has revealed successfully.
            uint256 winnerIndex = players[0].revealed ? 0 : 1;

            pendingWithdrawals[players[winnerIndex].addr] += PRIZE;
            profit += FEE;
        } else {
            // Refund both players if neither revealed.
            pendingWithdrawals[players[0].addr] += BET;
            pendingWithdrawals[players[1].addr] += BET;
        }

        resetRound();
    }

    function resetRound() private {
        delete players;
        tot = 0;
        deadline = 0;
        round++;
    }

    function withdraw() external {
        uint256 amount = pendingWithdrawals[msg.sender];

        require(amount > 0, "Nothing to withdraw");

        pendingWithdrawals[msg.sender] = 0;

        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Withdrawal failed");
    }

    function getProfit() external {
        require(msg.sender == owner, "Unauthorized");
        require(profit > 0, "No profit");

        uint256 amount = profit;
        profit = 0;

        (bool success, ) = payable(owner).call{value: amount}("");
        require(success, "Profit withdrawal failed");
    }
}