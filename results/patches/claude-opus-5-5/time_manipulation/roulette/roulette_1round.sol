pragma solidity ^0.4.25;

contract Roulette {
    address public owner;

    uint public constant BET_AMOUNT     = 10 ether;
    uint public constant ODDS           = 15;              // 1 in 15 chance
    uint public constant PRIZE          = BET_AMOUNT * ODDS; // fixed, fair payout
    uint public constant REVEAL_TIMEOUT = 250;             // blocks the house has to reveal

    struct Round {
        bytes32 houseCommit;   // keccak256(houseSecret)
        address player;
        bytes32 playerSeed;
        uint    betBlock;
        bool    settled;
    }

    mapping(uint => Round) public rounds;
    uint public nextRoundId;

    uint public reservedFunds;                       // prizes that must stay covered
    mapping(address => uint) public pendingWithdrawals;

    event RoundOpened(uint indexed roundId, bytes32 houseCommit);
    event BetPlaced(uint indexed roundId, address indexed player, bytes32 playerSeed);
    event RoundSettled(uint indexed roundId, address indexed player, bool won);

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() public payable {
        owner = msg.sender;
    }

    // Accept bankroll top-ups only. Plain sends no longer trigger a bet.
    function () public payable {
        require(msg.sender == owner);
    }

    // 1. House commits to a secret before any bet is placed.
    function openRound(bytes32 houseCommit) external onlyOwner returns (uint roundId) {
        require(houseCommit != bytes32(0));
        roundId = nextRoundId++;
        rounds[roundId].houseCommit = houseCommit;
        emit RoundOpened(roundId, houseCommit);
    }

    // 2. Player bets and supplies their own seed.
    function placeBet(uint roundId, bytes32 playerSeed) external payable {
        Round storage r = rounds[roundId];
        require(msg.value == BET_AMOUNT);
        require(r.houseCommit != bytes32(0));   // round exists
        require(r.player == address(0));        // not already taken
        require(msg.sender != owner);

        // The contract must be able to cover the prize if the player wins.
        require(address(this).balance >= reservedFunds + PRIZE);
        reservedFunds += PRIZE;

        r.player     = msg.sender;
        r.playerSeed = playerSeed;
        r.betBlock   = block.number;

        emit BetPlaced(roundId, msg.sender, playerSeed);
    }

    // 3. House reveals its secret. The outcome depends on both secrets.
    function reveal(uint roundId, bytes32 houseSecret) external onlyOwner {
        Round storage r = rounds[roundId];
        require(r.player != address(0));
        require(!r.settled);
        require(keccak256(abi.encodePacked(houseSecret)) == r.houseCommit);

        r.settled = true;
        reservedFunds -= PRIZE;

        uint random = uint(keccak256(abi.encodePacked(houseSecret, r.playerSeed, roundId))) % ODDS;
        bool won = (random == 0);

        if (won) {
            pendingWithdrawals[r.player] += PRIZE;
        }
        emit RoundSettled(roundId, r.player, won);
    }

    // If the house withholds the reveal, the player wins by default.
    function claimTimeout(uint roundId) external {
        Round storage r = rounds[roundId];
        require(msg.sender == r.player);
        require(!r.settled);
        require(block.number > r.betBlock + REVEAL_TIMEOUT);

        r.settled = true;
        reservedFunds -= PRIZE;
        pendingWithdrawals[r.player] += PRIZE;

        emit RoundSettled(roundId, r.player, true);
    }

    // Pull-payment: only the credited address can withdraw its own winnings.
    function withdraw() external {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);
        pendingWithdrawals[msg.sender] = 0;      // effects before interaction
        msg.sender.transfer(amount);
    }

    // The owner can withdraw only unreserved bankroll.
    function withdrawHouseFunds(uint amount) external onlyOwner {
        require(address(this).balance >= reservedFunds + amount);
        owner.transfer(amount);
    }
}