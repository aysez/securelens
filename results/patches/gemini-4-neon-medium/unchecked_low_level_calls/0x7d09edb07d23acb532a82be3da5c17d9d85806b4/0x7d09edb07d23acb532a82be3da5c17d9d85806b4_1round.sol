pragma solidity ^0.4.24;

contract PoCGame
{
    modifier onlyOwner()
    {
        require(msg.sender == owner, "Only owner");
        _;
    }

    modifier isOpenToPublic()
    {
        require(openToPublic, "Game not open");
        _;
    }

    modifier onlyRealPeople()
    {
        require(msg.sender == tx.origin, "Contracts not allowed");
        _;
    }

    modifier onlyPlayers()
    {
        require(wagers[msg.sender] > 0, "No active wager");
        _;
    }

    event Wager(uint256 amount, address depositer);
    event Win(uint256 amount, address paidTo);
    event Lose(uint256 amount, address loser);
    event Donate(uint256 amount, address paidTo, address donator);
    event DifficultyChanged(uint256 currentDifficulty);
    event BetLimitChanged(uint256 currentBetLimit);
    event Withdrawal(uint256 amount, address recipient);

    address private whale;
    uint256 betLimit;
    uint256 difficulty;
    uint256 private randomSeed;
    uint256 private nonce;
    address owner;
    mapping(address => uint256) timestamps;
    mapping(address => uint256) wagers;
    mapping(address => uint256) public pendingWithdrawals;
    uint256 private totalPendingWithdrawals;
    uint256 private pendingWhaleDonations;
    bool openToPublic;
    uint256 totalDonated;

    constructor(address whaleAddress, uint256 wagerLimit)
        onlyRealPeople()
        public
    {
        require(whaleAddress != address(0), "Invalid whale address");
        openToPublic = false;
        owner = msg.sender;
        whale = whaleAddress;
        totalDonated = 0;
        betLimit = wagerLimit;
    }

    function OpenToThePublic()
        onlyOwner()
        public
    {
        openToPublic = true;
    }

    function AdjustBetAmounts(uint256 amount)
        onlyOwner()
        public
    {
        betLimit = amount;
        emit BetLimitChanged(betLimit);
    }

    function AdjustDifficulty(uint256 amount)
        onlyOwner()
        public
    {
        require(amount >= 2, "Difficulty must be at least 2");
        difficulty = amount;
        emit DifficultyChanged(difficulty);
    }

    // In production, supply randomness via a VRF oracle (e.g., Chainlink VRF) or commit-reveal.
    function setRandomSeed(uint256 seed)
        onlyOwner()
        public
    {
        randomSeed = seed;
    }

    function() public payable { }

    function wager()
        isOpenToPublic()
        onlyRealPeople()
        payable
        public
    {
        require(msg.value == betLimit, "Incorrect wager amount");
        require(wagers[msg.sender] == 0, "Existing wager pending");

        timestamps[msg.sender] = block.number;
        wagers[msg.sender] = msg.value;
        emit Wager(msg.value, msg.sender);
    }

    function play()
        isOpenToPublic()
        onlyRealPeople()
        onlyPlayers()
        public
    {
        require(difficulty >= 2, "Difficulty not set");
        uint256 blockNumber = timestamps[msg.sender];
        require(blockNumber < block.number, "Wait for next block");

        uint256 wagerAmount = wagers[msg.sender];
        timestamps[msg.sender] = 0;
        wagers[msg.sender] = 0;

        nonce += 1;
        randomSeed = uint256(keccak256(abi.encodePacked(randomSeed, msg.sender, nonce)));
        uint256 winningNumber = (randomSeed % difficulty) + 1;

        if (winningNumber == difficulty / 2)
        {
            payout(msg.sender);
        }
        else
        {
            loseWager(wagerAmount / 2);
        }
    }

    function withdraw()
        public
    {
        uint256 amount = pendingWithdrawals[msg.sender];
        require(amount > 0, "No funds to withdraw");

        pendingWithdrawals[msg.sender] = 0;
        totalPendingWithdrawals -= amount;

        msg.sender.transfer(amount);
        emit Withdrawal(amount, msg.sender);
    }

    function donate()
        isOpenToPublic()
        public
        payable
    {
        donateToWhale(msg.value);
    }

    function flushToWhale()
        public
    {
        require(msg.sender == owner || msg.sender == whale, "Not authorized");
        uint256 amount = pendingWhaleDonations;
        require(amount > 0, "No pending donations");

        pendingWhaleDonations = 0;
        donateToWhale(amount);
    }

    function availablePot()
        internal
        view
        returns (uint256)
    {
        uint256 reserved = totalPendingWithdrawals + pendingWhaleDonations;
        if (address(this).balance <= reserved)
        {
            return 0;
        }
        return address(this).balance - reserved;
    }

    function payout(address winner)
        internal
    {
        uint256 ethToTransfer = availablePot() / 2;

        pendingWithdrawals[winner] += ethToTransfer;
        totalPendingWithdrawals += ethToTransfer;
        emit Win(ethToTransfer, winner);
    }

    function donateToWhale(uint256 amount)
        internal
    {
        require(amount > 0, "Amount must be greater than zero");
        totalDonated += amount;

        bool success = whale.call.value(amount)(bytes4(keccak256("donate()")));
        require(success, "Whale donation failed");

        emit Donate(amount, whale, msg.sender);
    }

    function loseWager(uint256 amount)
        internal
    {
        require(availablePot() >= amount, "Insufficient contract balance");
        pendingWhaleDonations += amount;
        emit Lose(amount, msg.sender);
    }

    function ethBalance()
        public
        view
        returns (uint256)
    {
        return address(this).balance;
    }

    function currentDifficulty()
        public
        view
        returns (uint256)
    {
        return difficulty;
    }

    function currentBetLimit()
        public
        view
        returns (uint256)
    {
        return betLimit;
    }

    function hasPlayerWagered(address player)
        public
        view
        returns (bool)
    {
        return wagers[player] > 0;
    }

    function winnersPot()
        public
        view
        returns (uint256)
    {
        return availablePot() / 2;
    }

    function transferAnyERC20Token(address tokenAddress, address tokenOwner, uint tokens)
        public
        onlyOwner()
        returns (bool success)
    {
        return ERC20Interface(tokenAddress).transfer(tokenOwner, tokens);
    }
}

contract ERC20Interface
{
    function transfer(address to, uint256 tokens) public returns (bool success);
}