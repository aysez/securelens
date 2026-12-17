pragma solidity ^0.4.24;

contract PoCGame
{
    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    modifier isOpenToPublic()
    {
        require(openToPublic);
        _;
    }

    modifier onlyRealPeople()
    {
        require(msg.sender == tx.origin);
        _;
    }

    modifier onlyPlayers()
    {
        require(wagers[msg.sender] > 0);
        _;
    }

    event Wager(uint256 amount, address depositer);
    event Win(uint256 amount, address paidTo);
    event Lose(uint256 amount, address loser);
    event Donate(uint256 amount, address paidTo, address donator);
    event DifficultyChanged(uint256 currentDifficulty);
    event BetLimitChanged(uint256 currentBetLimit);

    address private whale;
    uint256 betLimit;
    uint256 difficulty;
    uint256 private randomSeed;
    address owner;
    mapping(address => uint256) timestamps;
    mapping(address => uint256) wagers;
    mapping(address => uint256) public pendingWithdrawals;
    uint256 public totalPendingWithdrawals;
    uint256 public pendingWhaleDonations;
    bool openToPublic;
    uint256 totalDonated;

    constructor(address whaleAddress, uint256 wagerLimit)
        onlyRealPeople()
        public
    {
        require(whaleAddress != address(0));
        openToPublic = false;
        owner = msg.sender;
        whale = whaleAddress;
        totalDonated = 0;
        betLimit = wagerLimit;
        difficulty = 50000;
        randomSeed = uint256(keccak256(abi.encodePacked(block.number, msg.sender, whaleAddress)));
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
        require(amount > 0);
        difficulty = amount;
        emit DifficultyChanged(difficulty);
    }

    function() public payable { }

    function wager()
        isOpenToPublic()
        onlyRealPeople()
        payable
        public
    {
        require(betLimit > 0 && msg.value == betLimit);
        require(wagers[msg.sender] == 0);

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
        require(difficulty > 0);
        uint256 blockNumber = timestamps[msg.sender];
        require(blockNumber < block.number && block.number - blockNumber <= 256);

        timestamps[msg.sender] = 0;
        uint256 wagerAmount = wagers[msg.sender];
        wagers[msg.sender] = 0;

        bytes32 hash = keccak256(abi.encodePacked(blockhash(blockNumber), msg.sender, randomSeed));
        randomSeed = uint256(hash);
        uint256 threshold = (~uint256(0)) / difficulty;

        if (uint256(hash) < threshold)
        {
            payout(msg.sender);
        }
        else
        {
            loseWager(wagerAmount / 2);
        }
    }

    function donate()
        isOpenToPublic()
        public
        payable
    {
        donateToWhale(msg.value);
    }

    function payout(address winner)
        internal
    {
        uint256 reserved = totalPendingWithdrawals + pendingWhaleDonations;
        uint256 available = address(this).balance > reserved ? address(this).balance - reserved : 0;
        uint256 ethToTransfer = available / 2;

        pendingWithdrawals[winner] += ethToTransfer;
        totalPendingWithdrawals += ethToTransfer;
        emit Win(ethToTransfer, winner);
    }

    function withdrawWinnings()
        onlyRealPeople()
        public
    {
        uint256 amount = pendingWithdrawals[msg.sender];
        require(amount > 0);

        pendingWithdrawals[msg.sender] = 0;
        totalPendingWithdrawals -= amount;
        msg.sender.transfer(amount);
    }

    function donateToWhale(uint256 amount)
        internal
    {
        require(amount > 0);
        totalDonated += amount;
        require(whale.call.value(amount)(bytes4(keccak256("donate()"))));
        emit Donate(amount, whale, msg.sender);
    }

    function loseWager(uint256 amount)
        internal
    {
        pendingWhaleDonations += amount;
        emit Lose(amount, msg.sender);
    }

    function withdrawWhaleDonations()
        public
    {
        require(msg.sender == whale || msg.sender == owner);
        uint256 amount = pendingWhaleDonations;
        require(amount > 0);

        pendingWhaleDonations = 0;
        totalDonated += amount;
        require(whale.call.value(amount)(bytes4(keccak256("donate()"))));
        emit Donate(amount, whale, msg.sender);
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
        uint256 reserved = totalPendingWithdrawals + pendingWhaleDonations;
        if (address(this).balance <= reserved)
        {
            return 0;
        }
        return (address(this).balance - reserved) / 2;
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