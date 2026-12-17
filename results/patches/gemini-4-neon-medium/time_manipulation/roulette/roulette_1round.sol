pragma solidity ^0.4.25;

contract Roulette {
    address public owner;

    uint256 public constant BET_AMOUNT = 10 ether;
    uint256 public constant REVEAL_BLOCKS = 50;
    // (2^256 - 1) / 15 for an exact 1-in-15 win probability without modulo or strict equality
    uint256 public constant WIN_THRESHOLD =
        0x1111111111111111111111111111111111111111111111111111111111111111;

    bytes32 public houseCommit;
    bytes32 public playerSecret;
    address public player;
    uint256 public betBlock;
    bool public roundActive;
    bool public betPlaced;

    mapping(address => uint256) public pendingWithdrawals;
    uint256 public totalPendingWithdrawals;

    event RoundStarted(bytes32 houseCommit);
    event BetPlaced(address indexed player, bytes32 playerSecret);
    event RoundResolved(address indexed player, bool won, uint256 payout);
    event BetRefunded(address indexed player, uint256 amount);
    event Withdrawn(address indexed recipient, uint256 amount);

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() public payable {
        owner = msg.sender;
    }

    /// @notice House starts a new round by committing keccak256(abi.encodePacked(houseSecret))
    function startRound(bytes32 _houseCommit) external onlyOwner {
        require(!roundActive && !betPlaced);
        require(_houseCommit != bytes32(0));

        houseCommit = _houseCommit;
        roundActive = true;

        emit RoundStarted(_houseCommit);
    }

    /// @notice Player places a 10 ether bet along with their secret value
    function placeBet(bytes32 _playerSecret) external payable {
        require(roundActive && !betPlaced);
        require(msg.value == BET_AMOUNT);
        require(_playerSecret != bytes32(0));

        player = msg.sender;
        playerSecret = _playerSecret;
        betBlock = block.number;
        betPlaced = true;

        emit BetPlaced(msg.sender, _playerSecret);
    }

    /// @notice House reveals its secret to resolve the round
    function reveal(bytes32 _houseSecret) external onlyOwner {
        require(roundActive && betPlaced);
        require(keccak256(abi.encodePacked(_houseSecret)) == houseCommit);

        address currentPlayer = player;
        bytes32 currentPlayerSecret = playerSecret;

        // Reset round state before crediting payouts
        roundActive = false;
        betPlaced = false;
        houseCommit = bytes32(0);
        player = address(0);
        playerSecret = bytes32(0);
        betBlock = 0;

        uint256 randomValue = uint256(
            keccak256(abi.encodePacked(_houseSecret, currentPlayerSecret))
        );

        uint256 payout = 0;
        bool won = randomValue < WIN_THRESHOLD;

        if (won) {
            require(address(this).balance >= totalPendingWithdrawals);
            payout = address(this).balance - totalPendingWithdrawals;
            pendingWithdrawals[currentPlayer] += payout;
            totalPendingWithdrawals += payout;
        }

        emit RoundResolved(currentPlayer, won, payout);
    }

    /// @notice Allows the player to reclaim their bet if the house fails to reveal in time
    function claimTimeout() external {
        require(roundActive && betPlaced);
        require(msg.sender == player);
        require(block.number > betBlock + REVEAL_BLOCKS);

        roundActive = false;
        betPlaced = false;
        houseCommit = bytes32(0);
        player = address(0);
        playerSecret = bytes32(0);
        betBlock = 0;

        pendingWithdrawals[msg.sender] += BET_AMOUNT;
        totalPendingWithdrawals += BET_AMOUNT;

        emit BetRefunded(msg.sender, BET_AMOUNT);
    }

    /// @notice Pull-payment withdrawal for winnings or refunds
    function withdraw() external {
        uint256 amount = pendingWithdrawals[msg.sender];
        require(amount > 0);

        pendingWithdrawals[msg.sender] = 0;
        totalPendingWithdrawals -= amount;

        msg.sender.transfer(amount);

        emit Withdrawn(msg.sender, amount);
    }
}