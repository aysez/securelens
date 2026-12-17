pragma solidity ^0.4.24;

library SafeMath {
    function add(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
        uint256 c = a + b;
        require(c >= a);
        return c;
    }

    function sub(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
        require(b <= a);
        return a - b;
    }
}

contract ERC20Interface {
    function transfer(address to, uint256 tokens)
        public returns (bool success);
}

// An adapter backed by a verifiable randomness service.
// The adapter must verify randomness before calling fulfillRandomness.
contract RandomnessProvider {
    function requestRandomness(uint256 requestId) external;
}

contract PoCGame {
    using SafeMath for uint256;

    address private whale;
    address public owner;
    RandomnessProvider public randomnessProvider;

    uint256 private betLimit;
    uint256 private difficulty;
    uint256 private nextRequestId;

    bool private openToPublic;
    bool private locked;

    uint256 public totalDonated;
    uint256 public pendingDonations;
    uint256 public totalPendingWithdrawals;
    uint256 public totalReserved;

    struct WagerData {
        uint256 amount;
        uint256 wagerDifficulty;
        uint256 prize;
        uint256 requestId;
    }

    mapping(address => WagerData) private wagers;
    mapping(uint256 => address) private requestPlayers;
    mapping(address => uint256) public pendingWithdrawals;

    event Wager(uint256 amount, address indexed depositer);
    event Win(uint256 amount, address indexed paidTo);
    event Lose(uint256 amount, address indexed loser);

    event Donate(
        uint256 amount,
        address indexed paidTo,
        address indexed donator
    );

    event DifficultyChanged(uint256 currentDifficulty);
    event BetLimitChanged(uint256 currentBetLimit);

    event RandomnessRequested(
        uint256 indexed requestId,
        address indexed player
    );

    event Withdrawal(address indexed recipient, uint256 amount);
    event DonationTransferred(address indexed recipient, uint256 amount);

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier isOpenToPublic() {
        require(openToPublic);
        _;
    }

    modifier onlyPlayers() {
        require(wagers[msg.sender].amount > 0);
        _;
    }

    modifier onlyRandomnessProvider() {
        require(msg.sender == address(randomnessProvider));
        _;
    }

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    constructor(
        address whaleAddress,
        uint256 wagerLimit,
        address providerAddress
    )
        public
    {
        require(whaleAddress != address(0));
        require(providerAddress != address(0));
        require(wagerLimit > 0);
        require(isContract(providerAddress));

        owner = msg.sender;
        whale = whaleAddress;
        betLimit = wagerLimit;
        difficulty = 2;

        randomnessProvider = RandomnessProvider(providerAddress);
        openToPublic = false;
    }

    function isContract(address account)
        internal view returns (bool)
    {
        uint256 size;

        assembly {
            size := extcodesize(account)
        }

        return size > 0;
    }

    function OpenToThePublic()
        public
        onlyOwner
    {
        openToPublic = true;
    }

    function AdjustBetAmounts(uint256 amount)
        public
        onlyOwner
    {
        require(amount > 0);

        betLimit = amount;

        emit BetLimitChanged(betLimit);
    }

    function AdjustDifficulty(uint256 amount)
        public
        onlyOwner
    {
        require(amount >= 2);

        difficulty = amount;

        emit DifficultyChanged(difficulty);
    }

    function() public payable {}

    function availableBalance()
        public view returns (uint256)
    {
        return address(this).balance
            .sub(totalPendingWithdrawals)
            .sub(pendingDonations)
            .sub(totalReserved);
    }

    function wager()
        public
        payable
        isOpenToPublic
        nonReentrant
    {
        require(msg.value == betLimit);
        require(wagers[msg.sender].amount == 0);

        uint256 prize = availableBalance() / 2;

        require(prize > 0);
        require(prize >= msg.value / 2);

        // Reserve funds for either possible outcome.
        totalReserved = totalReserved.add(prize);

        wagers[msg.sender] = WagerData({
            amount: msg.value,
            wagerDifficulty: difficulty,
            prize: prize,
            requestId: 0
        });

        emit Wager(msg.value, msg.sender);
    }

    function play()
        public
        isOpenToPublic
        onlyPlayers
        nonReentrant
    {
        WagerData storage playerWager = wagers[msg.sender];

        // Prevent repeated randomness requests.
        require(playerWager.requestId == 0);

        nextRequestId = nextRequestId.add(1);

        uint256 requestId = nextRequestId;

        playerWager.requestId = requestId;
        requestPlayers[requestId] = msg.sender;

        emit RandomnessRequested(requestId, msg.sender);

        // Request independently verified randomness.
        randomnessProvider.requestRandomness(requestId);
    }

    function fulfillRandomness(
        uint256 requestId,
        uint256 randomValue
    )
        external
        onlyRandomnessProvider
        nonReentrant
    {
        address player = requestPlayers[requestId];

        require(player != address(0));

        WagerData memory playerWager = wagers[player];

        require(playerWager.amount > 0);
        require(playerWager.requestId == requestId);
        require(playerWager.wagerDifficulty >= 2);

        // Clear the wager before settlement to prevent replay.
        delete requestPlayers[requestId];
        delete wagers[player];

        totalReserved = totalReserved.sub(playerWager.prize);

        uint256 winningNumber =
            (randomValue % playerWager.wagerDifficulty).add(1);

        if (winningNumber == playerWager.wagerDifficulty / 2) {
            payout(player, playerWager.prize);
        } else {
            loseWager(player, playerWager.amount / 2);
        }
    }

    function donate()
        public
        payable
        isOpenToPublic
        nonReentrant
    {
        require(msg.value > 0);

        donateToWhale(msg.value);
    }

    function payout(address winner, uint256 amount)
        internal
    {
        require(winner != address(0));
        require(amount > 0);
        require(amount <= availableBalance());

        // Credit winnings instead of immediately sending ETH.
        pendingWithdrawals[winner] =
            pendingWithdrawals[winner].add(amount);

        totalPendingWithdrawals =
            totalPendingWithdrawals.add(amount);

        emit Win(amount, winner);
    }

    function withdrawWinnings()
        external
        nonReentrant
    {
        uint256 amount = pendingWithdrawals[msg.sender];

        require(amount > 0);

        // Checks-Effects-Interactions.
        pendingWithdrawals[msg.sender] = 0;

        totalPendingWithdrawals =
            totalPendingWithdrawals.sub(amount);

        // Check the result of the external call.
        require(msg.sender.call.value(amount)());

        emit Withdrawal(msg.sender, amount);
    }

    function donateToWhale(uint256 amount)
        internal
    {
        require(amount <= availableBalance());

        pendingDonations = pendingDonations.add(amount);

        emit Donate(amount, whale, msg.sender);
    }

    function loseWager(address player, uint256 amount)
        internal
    {
        require(amount <= availableBalance());

        // Record the donation without making an external call.
        pendingDonations = pendingDonations.add(amount);

        emit Lose(amount, player);
    }

    function transferDonations()
        external
        nonReentrant
    {
        uint256 amount = pendingDonations;

        require(amount > 0);

        // Update state before interacting with the whale.
        pendingDonations = 0;
        totalDonated = totalDonated.add(amount);

        // The destination is fixed during construction.
        // Revert the entire transaction if the call fails.
        require(
            whale.call.value(amount)(
                abi.encodeWithSignature("donate()")
            )
        );

        emit DonationTransferred(whale, amount);
    }

    function ethBalance()
        public view returns (uint256)
    {
        return address(this).balance;
    }

    function currentDifficulty()
        public view returns (uint256)
    {
        return difficulty;
    }

    function currentBetLimit()
        public view returns (uint256)
    {
        return betLimit;
    }

    function hasPlayerWagered(address player)
        public view returns (bool)
    {
        return wagers[player].amount > 0;
    }

    function winnersPot()
        public view returns (uint256)
    {
        return availableBalance() / 2;
    }

    function transferAnyERC20Token(
        address tokenAddress,
        address tokenOwner,
        uint256 tokens
    )
        public
        onlyOwner
        nonReentrant
        returns (bool success)
    {
        require(tokenAddress != address(0));
        require(tokenOwner != address(0));

        require(
            ERC20Interface(tokenAddress).transfer(
                tokenOwner,
                tokens
            )
        );

        return true;
    }
}