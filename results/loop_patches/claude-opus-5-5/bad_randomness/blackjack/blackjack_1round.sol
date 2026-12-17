pragma solidity ^0.4.9;

library Deck {
    // returns random number from 0 to 51
    // 'value' % 4 means suit (0 - Hearts, 1 - Spades, 2 - Diamonds, 3 - Clubs)
    // 'value' / 4 means: 0 - King, 1 - Ace, 2 - 10 - pip values, 11 - Jacket, 12 - Queen

    // Secure dealing: the card is derived from an unpredictable seed
    // (the hash of a block mined AFTER the player committed to the action).
    function deal(bytes32 seed, address player, uint8 cardNumber) internal constant returns (uint8) {
        return uint8(uint256(keccak256(seed, player, cardNumber)) % 52);
    }

    // Legacy signature kept for source compatibility only. It is NOT used by
    // the game and uses no block data; the real cards come from the
    // future-blockhash seed above, so this value says nothing about them.
    function deal(address player, uint8 cardNumber) internal constant returns (uint8) {
        return uint8(uint256(keccak256(player, cardNumber)) % 52);
    }

    function valueOf(uint8 card, bool isBigAce) internal constant returns (uint8) {
        uint8 value = card / 4;
        if (value == 0 || value == 11 || value == 12) {
            return 10;
        }
        if (value == 1 && isBigAce) {
            return 11;
        }
        return value;
    }

    function isAce(uint8 card) internal constant returns (bool) {
        return card / 4 == 1;
    }

    function isTen(uint8 card) internal constant returns (bool) {
        return card / 4 == 10;
    }
}


contract BlackJack {

    uint public minBet = 50 finney;
    uint public maxBet = 5 ether;

    uint8 BLACKJACK = 21;
    uint8 constant MAX_PLAYER_CARDS = 11;   // 11 cards always exceed 21

    enum GameState { Ongoing, Player, Tie, House }
    enum Action { None, Deal, Hit, Stand }

    struct Game {
        address player;
        uint bet;

        uint8[] houseCards;
        uint8[] playerCards;

        GameState state;
        uint8 cardsDealt;

        Action pending;      // action waiting for randomness
        uint commitBlock;    // block in which the action was requested
    }

    mapping (address => Game) public games;

    modifier gameIsGoingOn() {
        if (games[msg.sender].player == 0 || games[msg.sender].state != GameState.Ongoing) {
            throw;
        }
        _;
    }

    modifier noPendingAction() {
        if (games[msg.sender].pending != Action.None) {
            throw;
        }
        _;
    }

    event Deal(bool isUser, uint8 _card);
    event GameStatus(uint8 houseScore, uint8 houseScoreBig, uint8 playerScore, uint8 playerScoreBig);
    event Log(uint8 value);
    event ActionRequested(address indexed player, uint8 action, uint commitBlock);
    event ActionExpired(address indexed player);

    function BlackJack() {
    }

    function () payable {
    }

    // ---------------------------------------------------------------------
    // Phase 1: requests (no randomness consumed here)
    // ---------------------------------------------------------------------

    function deal() public payable {
        Game storage game = games[msg.sender];

        if (game.player != 0 && game.state == GameState.Ongoing) {
            throw; // game is already going on
        }
        if (msg.value < minBet || msg.value > maxBet) {
            throw; // incorrect bet
        }

        game.player = msg.sender;
        game.bet = msg.value;
        delete game.houseCards;
        delete game.playerCards;
        game.state = GameState.Ongoing;
        game.cardsDealt = 0;
        game.pending = Action.Deal;
        game.commitBlock = block.number;

        ActionRequested(msg.sender, uint8(Action.Deal), block.number);
    }

    function hit() public gameIsGoingOn noPendingAction {
        Game storage game = games[msg.sender];
        if (game.playerCards.length >= MAX_PLAYER_CARDS) {
            throw;
        }
        game.pending = Action.Hit;
        game.commitBlock = block.number;
        ActionRequested(msg.sender, uint8(Action.Hit), block.number);
    }

    function stand() public gameIsGoingOn noPendingAction {
        Game storage game = games[msg.sender];
        game.pending = Action.Stand;
        game.commitBlock = block.number;
        ActionRequested(msg.sender, uint8(Action.Stand), block.number);
    }

    // ---------------------------------------------------------------------
    // Phase 2: resolve using the hash of a block mined AFTER the request.
    // Anyone may call this; the outcome is fully determined by that hash.
    // ---------------------------------------------------------------------

    function resolve(address playerAddr) public {
        Game storage game = games[playerAddr];

        if (game.player == 0 || game.state != GameState.Ongoing || game.pending == Action.None) {
            throw;
        }

        uint revealBlock = game.commitBlock + 1;
        if (block.number <= revealBlock) {
            throw; // reveal block not mined yet
        }

        Action action = game.pending;
        game.pending = Action.None;

        // blockhash is only available for the last 256 blocks.
        // An unresolved request is forfeited, so withholding gives no advantage.
        if (block.number - revealBlock > 256) {
            game.state = GameState.House;
            ActionExpired(playerAddr);
            return;
        }

        bytes32 seed = block.blockhash(revealBlock);

        if (action == Action.Deal) {
            resolveDeal(game, seed);
        } else if (action == Action.Hit) {
            resolveHit(game, seed);
        } else if (action == Action.Stand) {
            resolveStand(game, seed);
        }
    }

    function resolveDeal(Game storage game, bytes32 seed) private {
        uint8 c;

        c = Deck.deal(seed, game.player, 0);
        game.playerCards.push(c);
        Deal(true, c);

        c = Deck.deal(seed, game.player, 1);
        game.houseCards.push(c);
        Deal(false, c);

        c = Deck.deal(seed, game.player, 2);
        game.playerCards.push(c);
        Deal(true, c);

        game.cardsDealt = 3;

        checkGameResult(game, false);
    }

    function resolveHit(Game storage game, bytes32 seed) private {
        uint8 nextCard = game.cardsDealt;
        uint8 c = Deck.deal(seed, game.player, nextCard);
        game.playerCards.push(c);
        game.cardsDealt = nextCard + 1;
        Deal(true, c);

        checkGameResult(game, false);
    }

    function resolveStand(Game storage game, bytes32 seed) private {
        // Bounded loop: the house stops at 17+, at most ~10 extra cards.
        while (true) {
            var (houseScore, houseScoreBig) = calculateScore(game.houseCards);
            uint8 effective = houseScoreBig <= BLACKJACK ? houseScoreBig : houseScore;
            if (effective >= 17) {
                break;
            }
            uint8 nextCard = game.cardsDealt;
            uint8 c = Deck.deal(seed, game.player, nextCard);
            game.houseCards.push(c);
            game.cardsDealt = nextCard + 1;
            Deal(false, c);
        }

        checkGameResult(game, true);
    }

    // ---------------------------------------------------------------------
    // Game result: state is updated BEFORE sending ether; payout goes to
    // game.player (not msg.sender, since anyone can call resolve()).
    // ---------------------------------------------------------------------

    function finish(Game storage game, GameState newState, uint payout) private {
        game.state = newState;
        if (payout > 0) {
            if (!game.player.send(payout)) throw;
        }
    }

    function checkGameResult(Game storage game, bool finishGame) private {

        var (houseScore, houseScoreBig) = calculateScore(game.houseCards);
        var (playerScore, playerScoreBig) = calculateScore(game.playerCards);

        GameStatus(houseScore, houseScoreBig, playerScore, playerScoreBig);

        if (houseScoreBig == BLACKJACK || houseScore == BLACKJACK) {
            if (playerScore == BLACKJACK || playerScoreBig == BLACKJACK) {
                finish(game, GameState.Tie, game.bet);
            } else {
                finish(game, GameState.House, 0);
            }
            return;
        }

        if (playerScore == BLACKJACK || playerScoreBig == BLACKJACK) {
            if (game.playerCards.length == 2 &&
                (Deck.isTen(game.playerCards[0]) || Deck.isTen(game.playerCards[1]))) {
                finish(game, GameState.Player, (game.bet * 5) / 2);
            } else {
                finish(game, GameState.Player, game.bet * 2);
            }
            return;
        }

        if (playerScore > BLACKJACK) {
            Log(1);
            finish(game, GameState.House, 0);
            return;
        }

        if (!finishGame) {
            return;
        }

        uint8 playerShortage = 0;
        uint8 houseShortage = 0;

        if (playerScoreBig > BLACKJACK) {
            if (playerScore > BLACKJACK) {
                finish(game, GameState.House, 0);
                return;
            } else {
                playerShortage = BLACKJACK - playerScore;
            }
        } else {
            playerShortage = BLACKJACK - playerScoreBig;
        }

        if (houseScoreBig > BLACKJACK) {
            if (houseScore > BLACKJACK) {
                finish(game, GameState.Player, game.bet * 2);
                return;
            } else {
                houseShortage = BLACKJACK - houseScore;
            }
        } else {
            houseShortage = BLACKJACK - houseScoreBig;
        }

        if (houseShortage == playerShortage) {
            finish(game, GameState.Tie, game.bet);
        } else if (houseShortage > playerShortage) {
            finish(game, GameState.Player, game.bet * 2);
        } else {
            finish(game, GameState.House, 0);
        }
    }

    function calculateScore(uint8[] storage cards) private constant returns (uint8, uint8) {
        uint8 score = 0;
        uint8 scoreBig = 0;
        bool bigAceUsed = false;
        for (uint i = 0; i < cards.length; ++i) {
            uint8 card = cards[i];
            if (Deck.isAce(card) && !bigAceUsed) {
                scoreBig += Deck.valueOf(card, true);
                bigAceUsed = true;
            } else {
                scoreBig += Deck.valueOf(card, false);
            }
            score += Deck.valueOf(card, false);
        }
        return (score, scoreBig);
    }

    // ---------------------------------------------------------------------
    // Views
    // ---------------------------------------------------------------------

    function getPlayerCard(uint8 id) public gameIsGoingOn constant returns (uint8) {
        if (id >= games[msg.sender].playerCards.length) {
            throw;
        }
        return games[msg.sender].playerCards[id];
    }

    function getHouseCard(uint8 id) public gameIsGoingOn constant returns (uint8) {
        if (id >= games[msg.sender].houseCards.length) {
            throw;
        }
        return games[msg.sender].houseCards[id];
    }

    function getPlayerCardsNumber() public gameIsGoingOn constant returns (uint) {
        return games[msg.sender].playerCards.length;
    }

    function getHouseCardsNumber() public gameIsGoingOn constant returns (uint) {
        return games[msg.sender].houseCards.length;
    }

    function getGameState() public constant returns (uint8) {
        if (games[msg.sender].player == 0) {
            throw;
        }

        Game storage game = games[msg.sender];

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
}