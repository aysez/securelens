pragma solidity ^0.8.24;

import {
    VRFConsumerBaseV2Plus
} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";

import {
    VRFV2PlusClient
} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

import {
    ReentrancyGuard
} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

library Deck {
    uint8 internal constant DECK_SIZE = 52;

    // Randomness must originate from a verified VRF response.
    function deal(uint256 randomWord) internal pure returns (uint8) {
        return uint8(randomWord % DECK_SIZE);
    }

    function valueOf(
        uint8 card,
        bool isBigAce
    ) internal pure returns (uint8) {
        require(card < DECK_SIZE, "Invalid card");

        uint8 value = card / 4;

        if (value == 0 || value == 11 || value == 12) {
            return 10;
        }

        if (value == 1 && isBigAce) {
            return 11;
        }

        return value;
    }

    function isAce(uint8 card) internal pure returns (bool) {
        return card / 4 == 1;
    }

    // Preserve the original contract's definition of a ten.
    function isTen(uint8 card) internal pure returns (bool) {
        return card / 4 == 10;
    }
}

contract BlackJack is VRFConsumerBaseV2Plus, ReentrancyGuard {
    uint256 public constant minBet = 0.05 ether;
    uint256 public constant maxBet = 5 ether;

    uint8 private constant BLACKJACK = 21;
    uint8 private constant MAX_CARDS = 22;

    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant CALLBACK_GAS_LIMIT = 1_500_000;

    uint256 public immutable subscriptionId;
    bytes32 public immutable keyHash;

    enum GameState {
        Ongoing,
        Player,
        Tie,
        House
    }

    enum Action {
        Deal,
        Hit,
        Stand
    }

    struct Game {
        address player;
        uint256 bet;
        uint8[22] houseCards;
        uint8[22] playerCards;
        uint8 houseCount;
        uint8 playerCount;
        GameState state;
        bool pending;
        uint256 requestId;
        uint256 reserved;
    }

    struct Request {
        address player;
        Action action;
    }

    mapping(address => Game) public games;
    mapping(uint256 => Request) private requests;
    mapping(address => uint256) public winnings;

    uint256 public totalReserved;
    uint256 public totalWinnings;

    event Deal(
        address indexed player,
        bool isUser,
        uint8 card
    );

    event GameStatus(
        address indexed player,
        uint8 houseScore,
        uint8 playerScore,
        GameState state
    );

    event RandomnessRequested(
        address indexed player,
        uint256 indexed requestId,
        Action action
    );

    event Withdrawal(
        address indexed player,
        uint256 amount
    );

    modifier gameIsGoingOn() {
        Game storage game = games[msg.sender];

        require(
            game.player == msg.sender &&
            game.state == GameState.Ongoing,
            "No active game"
        );

        _;
    }

    modifier noPendingRequest() {
        require(
            !games[msg.sender].pending,
            "Randomness request pending"
        );

        _;
    }

    constructor(
        address vrfCoordinator,
        uint256 _subscriptionId,
        bytes32 _keyHash
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        require(vrfCoordinator != address(0), "Invalid coordinator");
        require(_subscriptionId != 0, "Invalid subscription");
        require(_keyHash != bytes32(0), "Invalid key hash");

        subscriptionId = _subscriptionId;
        keyHash = _keyHash;
    }

    receive() external payable {}

    // Start a new game and request three independent random words.
    function deal() external payable nonReentrant {
        Game storage previousGame = games[msg.sender];

        require(
            previousGame.player == address(0) ||
            previousGame.state != GameState.Ongoing,
            "Game already active"
        );

        require(
            msg.value >= minBet && msg.value <= maxBet,
            "Invalid bet"
        );

        // Reserve the maximum possible payout, including the stake.
        uint256 reserve = (msg.value * 5) / 2;

        require(
            address(this).balance >=
                totalReserved + totalWinnings + reserve,
            "Insufficient house balance"
        );

        delete games[msg.sender];

        Game storage game = games[msg.sender];

        game.player = msg.sender;
        game.bet = msg.value;
        game.state = GameState.Ongoing;
        game.reserved = reserve;

        totalReserved += reserve;

        _requestRandomness(msg.sender, Action.Deal, 3);
    }

    // Request one additional player card.
    function hit()
        external
        nonReentrant
        gameIsGoingOn
        noPendingRequest
    {
        Game storage game = games[msg.sender];

        require(
            game.playerCount < MAX_CARDS,
            "Player card limit reached"
        );

        _requestRandomness(msg.sender, Action.Hit, 1);
    }

    // Commit to standing before the dealer's cards are known.
    function stand()
        external
        nonReentrant
        gameIsGoingOn
        noPendingRequest
    {
        _requestRandomness(msg.sender, Action.Stand, MAX_CARDS);
    }

    function _requestRandomness(
        address player,
        Action action,
        uint32 numberOfWords
    ) private {
        Game storage game = games[player];

        require(!game.pending, "Request already pending");

        game.pending = true;

        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: keyHash,
                subId: subscriptionId,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: CALLBACK_GAS_LIMIT,
                numWords: numberOfWords,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({
                        nativePayment: false
                    })
                )
            })
        );

        game.requestId = requestId;

        requests[requestId] = Request({
            player: player,
            action: action
        });

        emit RandomnessRequested(player, requestId, action);
    }

    // VRFConsumerBaseV2Plus authenticates the coordinator before
    // invoking this internal callback.
    function fulfillRandomWords(
        uint256 requestId,
        uint256[] calldata randomWords
    ) internal override {
        Request memory request = requests[requestId];

        // Ignore unknown or previously consumed requests.
        if (request.player == address(0)) {
            return;
        }

        Game storage game = games[request.player];

        // Ignore stale responses without modifying the active game.
        if (
            !game.pending ||
            game.requestId != requestId ||
            game.state != GameState.Ongoing
        ) {
            delete requests[requestId];
            return;
        }

        // Consume the request before processing its result.
        delete requests[requestId];

        game.pending = false;
        game.requestId = 0;

        if (request.action == Action.Deal) {
            // Preserve the original dealing order.
            _addPlayerCard(game, Deck.deal(randomWords[0]));
            _addHouseCard(game, Deck.deal(randomWords[1]));
            _addPlayerCard(game, Deck.deal(randomWords[2]));

            _checkGameResult(game, false);
        } else if (request.action == Action.Hit) {
            _addPlayerCard(game, Deck.deal(randomWords[0]));

            _checkGameResult(game, false);
        } else {
            _playHouse(game, randomWords);

            _checkGameResult(game, true);
        }
    }

    function _addPlayerCard(
        Game storage game,
        uint8 card
    ) private {
        require(
            game.playerCount < MAX_CARDS,
            "Player card limit reached"
        );

        game.playerCards[game.playerCount] = card;
        game.playerCount++;

        emit Deal(game.player, true, card);
    }

    function _addHouseCard(
        Game storage game,
        uint8 card
    ) private {
        require(
            game.houseCount < MAX_CARDS,
            "House card limit reached"
        );

        game.houseCards[game.houseCount] = card;
        game.houseCount++;

        emit Deal(game.player, false, card);
    }

    function _playHouse(
        Game storage game,
        uint256[] calldata randomWords
    ) private {
        uint8 houseScore = _calculateScore(
            game.houseCards,
            game.houseCount
        );

        uint256 index = 0;

        // Each dealer draw consumes a separate VRF word.
        while (
            houseScore < 17 &&
            game.houseCount < MAX_CARDS &&
            index < randomWords.length
        ) {
            uint8 newCard = Deck.deal(randomWords[index]);

            _addHouseCard(game, newCard);

            houseScore = _calculateScore(
                game.houseCards,
                game.houseCount
            );

            index++;
        }
    }

    function _checkGameResult(
        Game storage game,
        bool finishGame
    ) private {
        uint8 houseScore = _calculateScore(
            game.houseCards,
            game.houseCount
        );

        uint8 playerScore = _calculateScore(
            game.playerCards,
            game.playerCount
        );

        if (houseScore == BLACKJACK) {
            if (playerScore == BLACKJACK) {
                _settle(game, GameState.Tie, game.bet);
            } else {
                _settle(game, GameState.House, 0);
            }
        } else if (playerScore == BLACKJACK) {
            // Preserve the original natural blackjack payout rule.
            bool naturalBlackjack =
                game.playerCount == 2 &&
                (
                    Deck.isTen(game.playerCards[0]) ||
                    Deck.isTen(game.playerCards[1])
                );

            if (naturalBlackjack) {
                _settle(
                    game,
                    GameState.Player,
                    (game.bet * 5) / 2
                );
            } else {
                _settle(
                    game,
                    GameState.Player,
                    game.bet * 2
                );
            }
        } else if (playerScore > BLACKJACK) {
            _settle(game, GameState.House, 0);
        } else if (finishGame) {
            if (
                houseScore > BLACKJACK ||
                playerScore > houseScore
            ) {
                _settle(game, GameState.Player, game.bet * 2);
            } else if (houseScore == playerScore) {
                _settle(game, GameState.Tie, game.bet);
            } else {
                _settle(game, GameState.House, 0);
            }
        }

        emit GameStatus(
            game.player,
            houseScore,
            playerScore,
            game.state
        );
    }

    function _settle(
        Game storage game,
        GameState result,
        uint256 payout
    ) private {
        require(
            game.state == GameState.Ongoing,
            "Game already settled"
        );

        require(payout <= game.reserved, "Invalid payout");

        // Finalize the game before crediting any winnings.
        game.state = result;

        totalReserved -= game.reserved;
        game.reserved = 0;

        // Avoid external payment calls inside the VRF callback.
        if (payout != 0) {
            winnings[game.player] += payout;
            totalWinnings += payout;
        }
    }

    function withdraw() external nonReentrant {
        uint256 amount = winnings[msg.sender];

        require(amount > 0, "No winnings available");

        // Checks-effects-interactions.
        winnings[msg.sender] = 0;
        totalWinnings -= amount;

        (bool success, ) = payable(msg.sender).call{
            value: amount
        }("");

        require(success, "Withdrawal failed");

        emit Withdrawal(msg.sender, amount);
    }

    function _calculateScore(
        uint8[22] storage cards,
        uint8 count
    ) private view returns (uint8) {
        require(count <= MAX_CARDS, "Invalid card count");

        uint8 score = 0;
        bool hasAce = false;

        for (uint8 i = 0; i < count; i++) {
            uint8 card = cards[i];

            score += Deck.valueOf(card, false);

            if (Deck.isAce(card)) {
                hasAce = true;
            }
        }

        // Count one ace as 11 whenever this avoids a bust.
        if (hasAce && score <= 11) {
            score += 10;
        }

        return score;
    }

    function getPlayerCard(
        uint8 id
    ) external view gameIsGoingOn returns (uint8) {
        Game storage game = games[msg.sender];

        require(id < game.playerCount, "Invalid player card index");

        return game.playerCards[id];
    }

    function getHouseCard(
        uint8 id
    ) external view gameIsGoingOn returns (uint8) {
        Game storage game = games[msg.sender];

        require(id < game.houseCount, "Invalid house card index");

        return game.houseCards[id];
    }

    function getPlayerCardsNumber()
        external
        view
        gameIsGoingOn
        returns (uint256)
    {
        return games[msg.sender].playerCount;
    }

    function getHouseCardsNumber()
        external
        view
        gameIsGoingOn
        returns (uint256)
    {
        return games[msg.sender].houseCount;
    }

    function getGameState() external view returns (uint8) {
        Game storage game = games[msg.sender];

        require(game.player != address(0), "Game does not exist");

        if (game.state == GameState.Player) {
            return 1;
        }

        if (game.state == GameState.House) {
            return 2;
        }

        if (game.state == GameState.Tie) {
            return 3;
        }

        return 0;
    }

    function isRandomnessPending() external view returns (bool) {
        return games[msg.sender].pending;
    }
}