pragma solidity ^0.4.9;

library Deck {
	// Disabled insecure single-block deal; retained for interface compatibility.
	function deal(address, uint8) internal constant returns (uint8) {
		revert();
	}

	// Returns an unbiased card index from 0 to 51 derived from an unpredictable seed.
	function dealWithSeed(bytes32 seed, address player, uint8 cardNumber) internal constant returns (uint8) {
		uint256 maxValid = (~uint256(0) / 52) * 52;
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
		if (value == 0 || value == 11 || value == 12) { // Face cards
			return 10;
		}
		if (value == 1 && isBigAce) { // Ace is worth 11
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

	uint public minBet = 50 finney; // 0.05 eth
	uint public maxBet = 5 ether;

	uint8 constant BLACKJACK = 21;
	uint256 private gameNonce;

	enum GameState { Ongoing, Player, Tie, House }

	struct Game {
		address player;
		uint bet;

		uint8[] houseCards;
		uint8[] playerCards;

		GameState state;
		uint8 cardsDealt;
		uint256 commitBlock;
		uint256 nonce;
		bytes32 seed;
		bool dealt;
	}

	mapping (address => Game) public games;

	modifier gameIsGoingOn() {
		if (games[msg.sender].player == 0 || games[msg.sender].state != GameState.Ongoing) {
			revert(); // game doesn't exist or already finished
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

	function BlackJack() public {
	}

	function () public payable {
	}

	// Phase 1: starts a new game and commits the bet to the current block.
	// Cards are revealed in a later block via revealDeal() so the outcome
	// cannot be predicted or reverted in the same transaction.
	function deal() public payable {
		if (games[msg.sender].player != 0 && games[msg.sender].state == GameState.Ongoing) {
			revert(); // game is already going on
		}

		if (msg.value < minBet || msg.value > maxBet) {
			revert(); // incorrect bet
		}

		Game storage game = games[msg.sender];
		game.player = msg.sender;
		game.bet = msg.value;
		game.houseCards.length = 0;
		game.playerCards.length = 0;
		game.state = GameState.Ongoing;
		game.cardsDealt = 0;
		game.commitBlock = block.number;
		game.nonce = gameNonce;
		game.seed = 0;
		game.dealt = false;

		gameNonce += 1;
	}

	// Phase 2: deals the initial cards once commitBlock's blockhash is available.
	function revealDeal() public gameIsGoingOn {
		Game storage game = games[msg.sender];
		if (game.dealt) {
			revert(); // already dealt
		}
		if (block.number <= game.commitBlock) {
			revert(); // must wait for the next block
		}

		bytes32 bh = block.blockhash(game.commitBlock);
		if (bh == 0) {
			revert(); // commitBlock expired (>256 blocks ago); use refundExpired()
		}

		bytes32 gameSeed = keccak256(bh, msg.sender, game.nonce);
		game.seed = gameSeed;
		game.dealt = true;

		uint8 pCard0 = Deck.dealWithSeed(gameSeed, msg.sender, 0);
		game.playerCards.push(pCard0);
		emit Deal(true, pCard0);

		uint8 hCard0 = Deck.dealWithSeed(gameSeed, msg.sender, 1);
		game.houseCards.push(hCard0);
		emit Deal(false, hCard0);

		uint8 pCard1 = Deck.dealWithSeed(gameSeed, msg.sender, 2);
		game.playerCards.push(pCard1);
		emit Deal(true, pCard1);

		game.cardsDealt = 3;

		checkGameResult(game, false);
	}

	// Refunds the bet if revealDeal() was not called within 256 blocks.
	function refundExpired() public gameIsGoingOn {
		Game storage game = games[msg.sender];
		if (game.dealt || block.number <= game.commitBlock + 256) {
			revert();
		}

		uint refund = game.bet;
		game.state = GameState.Tie;
		if (!msg.sender.send(refund)) {
			revert();
		}
	}

	// deals one more card to the player
	function hit() public gameIsGoingOn {
		Game storage game = games[msg.sender];
		if (!game.dealt) {
			revert();
		}

		uint8 nextCard = game.cardsDealt;
		uint8 newCard = Deck.dealWithSeed(game.seed, msg.sender, nextCard);
		game.playerCards.push(newCard);
		game.cardsDealt = nextCard + 1;
		emit Deal(true, newCard);
		checkGameResult(game, false);
	}

	// finishes the game
	function stand() public gameIsGoingOn {
		Game storage game = games[msg.sender];
		if (!game.dealt) {
			revert();
		}

		uint8 houseScore;
		uint8 houseScoreBig;
		(houseScore, houseScoreBig) = calculateScore(game.houseCards);

		while (houseScoreBig < 17) {
			uint8 nextCard = game.cardsDealt;
			uint8 newCard = Deck.dealWithSeed(game.seed, msg.sender, nextCard);
			game.houseCards.push(newCard);
			game.cardsDealt = nextCard + 1;
			houseScoreBig += Deck.valueOf(newCard, true);
			emit Deal(false, newCard);
		}

		checkGameResult(game, true);
	}

	// @param finishGame - whether to finish the game or not (in case of Blackjack the game finishes anyway)
	function checkGameResult(Game storage game, bool finishGame) private {
		uint8 houseScore;
		uint8 houseScoreBig;
		(houseScore, houseScoreBig) = calculateScore(game.houseCards);

		uint8 playerScore;
		uint8 playerScoreBig;
		(playerScore, playerScoreBig) = calculateScore(game.playerCards);

		emit GameStatus(houseScore, houseScoreBig, playerScore, playerScoreBig);

		if (houseScoreBig == BLACKJACK || houseScore == BLACKJACK) {
			if (playerScore == BLACKJACK || playerScoreBig == BLACKJACK) {
				// TIE
				game.state = GameState.Tie;
				if (!msg.sender.send(game.bet)) revert();
				return;
			} else {
				// HOUSE WON
				game.state = GameState.House;
				return;
			}
		} else {
			if (playerScore == BLACKJACK || playerScoreBig == BLACKJACK) {
				// PLAYER WON
				game.state = GameState.Player;
				if (game.playerCards.length == 2 && (Deck.isTen(game.playerCards[0]) || Deck.isTen(game.playerCards[1]))) {
					// Natural blackjack => return x2.5
					if (!msg.sender.send((game.bet * 5) / 2)) revert();
				} else {
					// Usual blackjack => return x2
					if (!msg.sender.send(game.bet * 2)) revert();
				}
				return;
			} else {
				if (playerScore > BLACKJACK) {
					// BUST, HOUSE WON
					emit Log(1);
					game.state = GameState.House;
					return;
				}

				if (!finishGame) {
					return; // continue the game
				}

				uint8 playerShortage = 0;
				uint8 houseShortage = 0;

				if (playerScoreBig > BLACKJACK) {
					if (playerScore > BLACKJACK) {
						// HOUSE WON
						game.state = GameState.House;
						return;
					} else {
						playerShortage = BLACKJACK - playerScore;
					}
				} else {
					playerShortage = BLACKJACK - playerScoreBig;
				}

				if (houseScoreBig > BLACKJACK) {
					if (houseScore > BLACKJACK) {
						// PLAYER WON
						game.state = GameState.Player;
						if (!msg.sender.send(game.bet * 2)) revert();
						return;
					} else {
						houseShortage = BLACKJACK - houseScore;
					}
				} else {
					houseShortage = BLACKJACK - houseScoreBig;
				}

				if (houseShortage == playerShortage) {
					// TIE
					game.state = GameState.Tie;
					if (!msg.sender.send(game.bet)) revert();
				} else if (houseShortage > playerShortage) {
					// PLAYER WON
					game.state = GameState.Player;
					if (!msg.sender.send(game.bet * 2)) revert();
				} else {
					game.state = GameState.House;
				}
			}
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

	function getPlayerCard(uint8 id) public gameIsGoingOn constant returns(uint8) {
		if (id >= games[msg.sender].playerCards.length) {
			revert();
		}
		return games[msg.sender].playerCards[id];
	}

	function getHouseCard(uint8 id) public gameIsGoingOn constant returns(uint8) {
		if (id >= games[msg.sender].houseCards.length) {
			revert();
		}
		return games[msg.sender].houseCards[id];
	}

	function getPlayerCardsNumber() public gameIsGoingOn constant returns(uint) {
		return games[msg.sender].playerCards.length;
	}

	function getHouseCardsNumber() public gameIsGoingOn constant returns(uint) {
		return games[msg.sender].houseCards.length;
	}

	function getGameState() public constant returns (uint8) {
		if (games[msg.sender].player == 0) {
			revert(); // game doesn't exist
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

		return 0; // the game is still going on
	}
}