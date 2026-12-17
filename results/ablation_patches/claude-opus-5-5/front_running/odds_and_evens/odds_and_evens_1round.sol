pragma solidity ^0.4.24;

contract OddsAndEvens {

    struct Player {
        address addr;
        bytes32 commitment;   // keccak256(abi.encodePacked(number, salt, addr))
        uint number;
        bool revealed;
    }

    uint constant BET            = 1 ether;
    uint constant PRIZE          = 1800 finney;
    uint constant FEE            = 2 * BET - PRIZE;   // 200 finney house edge
    uint constant COMMIT_PERIOD  = 1 days;
    uint constant REVEAL_PERIOD  = 1 days;

    Player[2] public players;
    uint8 public tot;
    uint public commitDeadline;
    uint public revealDeadline;

    address public owner;
    uint public ownerProfit;
    mapping(address => uint) public pendingWithdrawals;

    // A commitment may only ever be used once: once revealed, its (number, salt)
    // is public, so reusing it would let the opponent front-run again.
    mapping(bytes32 => bool) public usedCommitments;

    event Committed(address indexed player);
    event Revealed(address indexed player, uint number);
    event Winner(address indexed winner, uint prize);

    constructor() public {
        owner = msg.sender;
    }

    // Helper to compute a commitment OFF-CHAIN (call locally, never send as a tx).
    // `salt` must be a secret, random 32-byte value, fresh for every game.
    function computeCommitment(uint number, bytes32 salt, address player)
        public pure returns (bytes32)
    {
        return keccak256(abi.encodePacked(number, salt, player));
    }

    // Original entry point kept for interface compatibility.
    // The argument is the commitment (as uint), NOT the clear-text number;
    // sending the clear-text number would reintroduce the front-running bug.
    function play(uint number) public payable {
        _commit(msg.sender, bytes32(number));
    }

    // Phase 1: commit to a hidden number
    function commit(bytes32 commitment) public payable {
        _commit(msg.sender, commitment);
    }

    function _commit(address sender, bytes32 commitment) private {
        require(msg.value == BET);
        require(tot < 2);
        require(commitment != bytes32(0));
        require(!usedCommitments[commitment]);
        if (tot == 1) {
            require(sender != players[0].addr);
        }

        usedCommitments[commitment] = true;
        players[tot] = Player(sender, commitment, 0, false);
        tot++;
        emit Committed(sender);

        if (tot == 1) {
            commitDeadline = now + COMMIT_PERIOD;
        } else {
            revealDeadline = now + REVEAL_PERIOD;
        }
    }

    // Phase 2: reveal the number
    function reveal(uint number, bytes32 salt) public {
        require(tot == 2);
        require(now <= revealDeadline);

        uint8 i;
        if (players[0].addr == msg.sender) {
            i = 0;
        } else if (players[1].addr == msg.sender) {
            i = 1;
        } else {
            revert();
        }

        Player storage p = players[i];
        require(!p.revealed);
        require(keccak256(abi.encodePacked(number, salt, msg.sender)) == p.commitment);

        p.number = number;
        p.revealed = true;
        emit Revealed(msg.sender, number);

        if (players[0].revealed && players[1].revealed) {
            andTheWinnerIs();
        }
    }

    function andTheWinnerIs() private {
        // Parity of the sum is preserved even on uint wrap-around (2^256 is even)
        uint n = players[0].number + players[1].number;
        address winner = (n % 2 == 0) ? players[0].addr : players[1].addr;

        pendingWithdrawals[winner] += PRIZE;
        ownerProfit += FEE;
        emit Winner(winner, PRIZE);

        resetGame();
    }

    // Resolve stalled games
    function claimTimeout() public {
        if (tot == 1) {
            // Nobody joined in time: refund the lone player
            require(now > commitDeadline);
            pendingWithdrawals[players[0].addr] += BET;
            resetGame();
        } else if (tot == 2) {
            require(now > revealDeadline);
            bool r0 = players[0].revealed;
            bool r1 = players[1].revealed;

            if (r0 && !r1) {
                pendingWithdrawals[players[0].addr] += PRIZE;
                ownerProfit += FEE;
                emit Winner(players[0].addr, PRIZE);
            } else if (r1 && !r0) {
                pendingWithdrawals[players[1].addr] += PRIZE;
                ownerProfit += FEE;
                emit Winner(players[1].addr, PRIZE);
            } else {
                // Neither revealed: refund both stakes
                pendingWithdrawals[players[0].addr] += BET;
                pendingWithdrawals[players[1].addr] += BET;
            }
            resetGame();
        } else {
            revert();
        }
    }

    function resetGame() private {
        delete players;
        tot = 0;
        commitDeadline = 0;
        revealDeadline = 0;
    }

    // Pull-payment withdrawal for players
    function withdraw() public {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);
        pendingWithdrawals[msg.sender] = 0;   // effects before interaction
        msg.sender.transfer(amount);
    }

    // Owner can only take accumulated house fees, never player stakes
    function getProfit() public {
        require(msg.sender == owner);
        uint amount = ownerProfit;
        require(amount > 0);
        ownerProfit = 0;
        owner.transfer(amount);
    }
}