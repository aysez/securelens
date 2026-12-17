pragma solidity ^0.4.9;

library Deck {
    function deal(bytes32 seed, address player, uint8 cardNumber) internal constant returns (uint8) {
        uint256 maxValid = (0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff / 52) * 52;
        uint256 nonce = 0;
        uint256 rand = uint256(keccak256(seed, player, cardNumber, nonce));
        while (rand >= maxValid) {
            nonce++;
            rand = uint256(keccak256(seed, player, cardNumber, nonce));
        }
        return uint8(rand % 52);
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
    using Deck for *;

    address public owner;
    bytes32 public seedCommitment;
    bytes32 public currentSeed;
    uint256 public seedNonce;

    uint public minBet = 50 finney;
    uint public maxBet = 5 ether;

    uint8 constant BLACKJACK = 21;
    uint8 constant MAX_CARDS = 21;

    enum GameState { Ongoing, Player, Tie, House }

    struct Game {
        address player;
        uint bet;
        bytes32 seed;

        uint8[21] houseCards;
        uint8 houseCardsCount;
        uint8[21] playerCards;
        uint8 playerCardsCount;

        GameState state;
        uint8 cardsDealt;
    }

    mapping (address => Game) public games;

    modifier onlyOwner() {
        if (msg.sender != owner) {
            throw;
        }
        _;
    }

    modifier gameIsGoingOn() {
        if (games[msg.sender].player == 0 || games[msg.sender].state != GameState.Ongoing) {
            throw;
        }
        _;
    }

    event Deal(
        bool isUser,
        uint8 _card
    );

    event GameStatus(
        uint8 houseScore,
        uint8 houseScoreBig,
        uint8 playerScore,
        uint8 playerScoreBig
    );

    event Log(
        uint8 value
    );

    function BlackJack() {
        owner = msg.sender;
    }

    function () payable {
    }

    function commitSeed(bytes32 _commitment) public onlyOwner {
        seedCommitment = _commitment;
    }

    function revealSeed(bytes32 _seed) public onlyOwner {
        if (keccak256(_seed) != seedCommitment || _seed == 0) {
            throw;
        }
        currentSeed = _seed;
        seedCommitment = 0;
    }

    function deal() public payable {
        if (games[msg.sender].player != 0 && games[msg.sender].state == GameState.Ongoing) {
            throw;
        }

        if (msg.value < minBet || msg.value > maxBet) {
            throw;
        }

        if (currentSeed == 0) {
            throw;
        }

        bytes32 gameSeed = keccak256(currentSeed, msg.sender, seedNonce);
        seedNonce += 1;

        games[msg.sender].player = msg.sender;
        games[msg.sender].bet = msg.value;
        games[msg.sender].seed = gameSeed;
        games[msg.sender].state = GameState.Ongoing;
        games[msg.sender].cardsDealt = 3;

        uint8 pCard0 = Deck.deal(gameSeed, msg.sender, 0);
        games[msg.sender].playerCards[0] = pCard0;
        Deal(true, pCard0);

        uint8 hCard0 = Deck.deal(gameSeed, msg.sender, 1);
        games[msg.sender].houseCards[0] = hCard0;
        Deal(false, hCard0);

        uint8 pCard1 = Deck.deal(gameSeed, msg.sender, 2);
        games[msg.sender].playerCards[1] = pCard1;
        Deal(true, pCard1);

        games[msg.sender].houseCardsCount = 1;
        games[msg.sender].playerCardsCount = 2;

        checkGameResult(games[msg.sender], false);
    }

    function hit() public gameIsGoingOn {
        uint8 count = games[msg.sender].playerCardsCount;
        if (count >= MAX_CARDS) {
            throw;
        }

        uint8 nextCard = games[msg.sender].cardsDealt;
        uint8 newCard = Deck.deal(games[msg.sender].seed, msg.sender, nextCard);
        games[msg.sender].playerCards[count] = newCard;
        games[msg.sender].playerCardsCount = count + 1;
        games[msg.sender].cardsDealt = nextCard + 1;

        Deal(true, newCard);
        checkGameResult(games[msg.sender], false);
    }

    function stand() public gameIsGoingOn {
        uint8 houseScore;
        uint8 houseScoreBig;
        (houseScore, houseScoreBig) = calculateScore(games[msg.sender].houseCards, games[msg.sender].houseCardsCount);

        while (houseScoreBig < 17 && games[msg.sender].houseCardsCount < MAX_CARDS) {
            uint8 count = games[msg.sender].houseCardsCount;
            uint8 nextCard = games[msg.sender].cardsDealt;
            uint8 newCard = Deck.deal(games[msg.sender].seed, msg.sender, nextCard);
            games[msg.sender].houseCards[count] = newCard;
            games[msg.sender].houseCardsCount = count + 1;
            games[msg.sender].cardsDealt = nextCard + 1;
            houseScoreBig += Deck.valueOf(newCard, true);
            Deal(false, newCard);
        }

        checkGameResult(games[msg.sender], true);
    }

    function checkGameResult(Game game, bool finishGame) private {
        uint8 houseScore;
        uint8 houseScoreBig;
        (houseScore, houseScoreBig) = calculateScore(game.houseCards, game.houseCardsCount);

        uint8 playerScore;
        uint8 playerScoreBig;
        (playerScore, playerScoreBig) = calculateScore(game.playerCards, game.playerCardsCount);

        GameStatus(houseScore, houseScoreBig, playerScore, playerScoreBig);

        if (houseScoreBig == BLACKJACK || houseScore == BLACKJACK) {
            if (playerScore == BLACKJACK || playerScoreBig == BLACKJACK) {
                games[msg.sender].state = GameState.Tie;
                if (!msg.sender.send(game.bet)) throw;
                return;
            } else {
                games[msg.sender].state = GameState.House;
                return;
            }
        } else {
            if (playerScore == BLACKJACK || playerScoreBig == BLACKJACK) {
                games[msg.sender].state = GameState.Player;
                if (game.playerCardsCount == 2 && (Deck.isTen(game.playerCards[0]) || Deck.isTen(game.playerCards[1]))) {
                    if (!msg.sender.send((game.bet * 5) / 2)) throw;
                } else {
                    if (!msg.sender.send(game.bet * 2)) throw;
                }
                return;
            } else {
                if (playerScore > BLACKJACK) {
                    Log(1);
                    games[msg.sender].state = GameState.House;
                    return;
                }

                if (!finishGame) {
                    return;
                }

                uint8 playerShortage = 0;
                uint8 houseShortage = 0;

                if (playerScoreBig > BLACKJACK) {
                    if (playerScore > BLACKJACK) {
                        games[msg.sender].state = GameState.House;
                        return;
                    } else {
                        playerShortage = BLACKJACK - playerScore;
                    }
                } else {
                    playerShortage = BLACKJACK - playerScoreBig;
                }

                if (houseScoreBig > BLACKJACK) {
                    if (houseScore > BLACKJACK) {
                        games[msg.sender].state = GameState.Player;
                        if (!msg.sender.send(game.bet * 2)) throw;
                        return;
                    } else {
                        houseShortage = BLACKJACK - houseScore;
                    }
                } else {
                    houseShortage = BLACKJACK - houseScoreBig;
                }

                if (houseShortage == playerShortage) {
                    games[msg.sender].state = GameState.Tie;
                    if (!msg.sender.send(game.bet)) throw;
                } else if (houseShortage > playerShortage) {
                    games[msg.sender].state = GameState.Player;
                    if (!msg.sender.send(game.bet * 2)) throw;
                } else {
                    games[msg.sender].state = GameState.House;
                }
            }
        }
    }

    function calculateScore(uint8[21] cards, uint8 count) private constant returns (uint8, uint8) {
        uint8 score = 0;
        uint8 scoreBig = 0;
        bool bigAceUsed = false;
        for (uint8 i = 0; i < count; ++i) {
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

    function getPlayerCard(uint8 id) public gameIsGoingOn constant returns (uint8) {
        if (id >= games[msg.sender].playerCardsCount) {
            throw;
        }
        return games[msg.sender].playerCards[id];
    }

    function getHouseCard(uint8 id) public gameIsGoingOn constant returns (uint8) {
        if (id >= games[msg.sender].houseCardsCount) {
            throw;
        }
        return games[msg.sender].houseCards[id];
    }

    function getPlayerCardsNumber() public gameIsGoingOn constant returns (uint) {
        return games[msg.sender].playerCardsCount;
    }

    function getHouseCardsNumber() public gameIsGoingOn constant returns (uint) {
        return games[msg.sender].houseCardsCount;
    }

    function getGameState() public constant returns (uint8) {
        if (games[msg.sender].player == 0) {
            throw;
        }

        Game game = games[msg.sender];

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