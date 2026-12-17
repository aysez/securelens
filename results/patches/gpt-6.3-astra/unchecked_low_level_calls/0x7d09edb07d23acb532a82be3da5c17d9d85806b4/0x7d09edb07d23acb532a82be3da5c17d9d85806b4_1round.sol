pragma solidity ^0.4.24;


/**
 * Interface for a trusted verifiable randomness provider.
 *
 * The provider must generate a unique request ID and subsequently
 * call fulfillRandomness() with verified randomness.
 */
contract RandomnessProvider {
    function requestRandomness()
        external
        returns (bytes32 requestId);
}


contract ERC20Interface {
    function transfer(address to, uint256 tokens)
        public
        returns (bool success);
}


contract PoCGame {

    address private whale;
    address private owner;

    RandomnessProvider private randomnessProvider;

    uint256 private betLimit;
    uint256 private difficulty;
    uint256 private totalDonated;
    uint256 private reservedFunds;

    bool private openToPublic;
    bool private locked;

    struct PlayerWager {
        uint256 amount;
        uint256 wagerDifficulty;
        uint256 potentialPayout;
        bytes32 requestId;
    }

    mapping(address => PlayerWager) private wagers;
    mapping(bytes32 => address) private requestPlayers;
    mapping(bytes32 => bool) private usedRequests;

    mapping(address => uint256) public pendingWithdrawals;

    uint256 public pendingDonations;


    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier isOpenToPublic() {
        require(openToPublic);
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


    event Wager(uint256 amount, address depositer);
    event Win(uint256 amount, address paidTo);
    event Lose(uint256 amount, address loser);
    event Donate(uint256 amount, address paidTo, address donator);
    event DifficultyChanged(uint256 currentDifficulty);
    event BetLimitChanged(uint256 currentBetLimit);

    event RandomnessRequested(
        bytes32 indexed requestId,
        address indexed player
    );

    event Withdrawal(
        address indexed player,
        uint256 amount
    );

    event DonationsTransferred(uint256 amount);


    constructor(
        address whaleAddress,
        uint256 wagerLimit,
        address providerAddress
    )
        public
    {
        require(whaleAddress != address(0));
        require(providerAddress != address(0));
        require(whaleAddress != address(this));
        require(wagerLimit > 0);
        require(isContract(whaleAddress));
        require(isContract(providerAddress));

        owner = msg.sender;
        whale = whaleAddress;

        randomnessProvider = RandomnessProvider(providerAddress);

        betLimit = wagerLimit;
        difficulty = 10;
        openToPublic = false;
    }


    function isContract(address account)
        internal
        view
        returns (bool)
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


    function()
        external
        payable
    {
    }


    function wager()
        public
        payable
        isOpenToPublic
        nonReentrant
    {
        require(msg.value == betLimit);
        require(msg.value > 0);
        require(wagers[msg.sender].amount == 0);

        uint256 availableFunds = safeSub(
            address(this).balance,
            reservedFunds
        );

        uint256 potentialPayout = availableFunds / 2;

        require(potentialPayout > 0);

        // Reserve enough ETH to cover either outcome.
        reservedFunds = safeAdd(
            reservedFunds,
            potentialPayout
        );

        wagers[msg.sender] = PlayerWager({
            amount: msg.value,
            wagerDifficulty: difficulty,
            potentialPayout: potentialPayout,
            requestId: bytes32(0)
        });

        emit Wager(msg.value, msg.sender);

        // Request randomness immediately so the player cannot
        // choose when to request a result for an existing wager.
        bytes32 requestId = randomnessProvider.requestRandomness();

        require(requestId != bytes32(0));
        require(!usedRequests[requestId]);

        usedRequests[requestId] = true;
        requestPlayers[requestId] = msg.sender;
        wagers[msg.sender].requestId = requestId;

        emit RandomnessRequested(requestId, msg.sender);
    }


    /**
     * Only the configured randomness provider can resolve wagers.
     * No ETH is transferred during this callback.
     */
    function fulfillRandomness(
        bytes32 requestId,
        uint256 randomness
    )
        external
        onlyRandomnessProvider
        nonReentrant
    {
        address player = requestPlayers[requestId];

        require(player != address(0));

        PlayerWager memory playerWager = wagers[player];

        require(playerWager.amount > 0);
        require(playerWager.requestId == requestId);
        require(playerWager.wagerDifficulty >= 2);

        // Clear the request before processing the outcome.
        delete requestPlayers[requestId];
        delete wagers[player];

        uint256 winningNumber =
            (randomness % playerWager.wagerDifficulty) + 1;

        if (
            winningNumber ==
            playerWager.wagerDifficulty / 2
        ) {
            payout(player, playerWager.potentialPayout);
        } else {
            reservedFunds = safeSub(
                reservedFunds,
                playerWager.potentialPayout
            );

            loseWager(player, playerWager.amount / 2);
        }
    }


    /**
     * Credit winnings instead of transferring ETH directly.
     * The payout is already reserved when the wager is placed.
     */
    function payout(address winner, uint256 amount)
        internal
    {
        require(winner != address(0));
        require(amount > 0);

        pendingWithdrawals[winner] = safeAdd(
            pendingWithdrawals[winner],
            amount
        );

        emit Win(amount, winner);
    }


    /**
     * Players can withdraw only their own credited winnings.
     */
    function withdraw()
        public
        nonReentrant
    {
        uint256 amount = pendingWithdrawals[msg.sender];

        require(amount > 0);

        // Checks-Effects-Interactions.
        pendingWithdrawals[msg.sender] = 0;
        reservedFunds = safeSub(reservedFunds, amount);

        require(msg.sender.call.value(amount)(""));

        emit Withdrawal(msg.sender, amount);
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


    /**
     * The fixed recipient is configured during deployment.
     * A failed external call reverts the entire transaction.
     */
    function donateToWhale(uint256 amount)
        internal
    {
        require(amount > 0);
        require(isContract(whale));

        totalDonated = safeAdd(totalDonated, amount);

        require(
            whale.call.value(amount)(
                abi.encodeWithSignature("donate()")
            )
        );

        emit Donate(amount, whale, msg.sender);
    }


    /**
     * Queue lost wagers so a failing donation recipient cannot
     * prevent the randomness callback from resolving the game.
     */
    function loseWager(address player, uint256 amount)
        internal
    {
        pendingDonations = safeAdd(
            pendingDonations,
            amount
        );

        reservedFunds = safeAdd(
            reservedFunds,
            amount
        );

        emit Lose(amount, player);
    }


    /**
     * Anyone may trigger delivery, but ETH can only be sent
     * to the configured whale contract.
     */
    function withdrawDonations()
        public
        nonReentrant
    {
        uint256 amount = pendingDonations;

        require(amount > 0);
        require(isContract(whale));

        pendingDonations = 0;

        reservedFunds = safeSub(
            reservedFunds,
            amount
        );

        totalDonated = safeAdd(
            totalDonated,
            amount
        );

        require(
            whale.call.value(amount)(
                abi.encodeWithSignature("donate()")
            )
        );

        emit DonationsTransferred(amount);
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
        return wagers[player].amount > 0;
    }


    function winnersPot()
        public
        view
        returns (uint256)
    {
        return safeSub(
            address(this).balance,
            reservedFunds
        ) / 2;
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
        require(isContract(tokenAddress));

        require(
            ERC20Interface(tokenAddress).transfer(
                tokenOwner,
                tokens
            )
        );

        return true;
    }


    function safeAdd(uint256 a, uint256 b)
        internal
        pure
        returns (uint256)
    {
        uint256 c = a + b;

        require(c >= a);

        return c;
    }


    function safeSub(uint256 a, uint256 b)
        internal
        pure
        returns (uint256)
    {
        require(b <= a);

        return a - b;
    }
}