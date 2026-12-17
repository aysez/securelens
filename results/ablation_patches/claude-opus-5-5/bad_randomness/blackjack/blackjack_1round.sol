pragma solidity ^0.4.9;

library Deck {
	// returns random number from 0 to 51
	// 'value' % 4 means suit, 'value' / 4 means rank (0 - King, 1 - Ace, 2..10 pips, 11 - Jack, 12 - Queen)
	// The seed is the hash of the block in which the action was committed,
	// which is unknown while the committing transaction executes.
	function deal(bytes32 seed, address player, uint8 cardNumber) internal constant returns (uint8) {
		return uint8(uint256(keccak256(seed, player, cardNumber)) % 52);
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

	uint8 BLACKJACK = 21;

	enum GameState { Ongoing, Player, Tie, House }
	enum Action { None, Deal, Hit, Stand }

	struct Game {
		address player;
		uint bet;

		uint8[] houseCards;
		uint8[] playerCards;

		GameState state;
		uint8 cardsDealt;
	}

	// in-memory simulation of a pending action
	struct Sim {
		uint8[] house;
		uint8 houseLen;
		uint8[] player;
		uint8 playerLen;
		uint8 cardsDealt;
		GameState state;
		uint payout;
		bool ready;     // false => reveal block hash not available yet
		bool expired;   // true  => request older than 256 blocks, forfeited
	}

	mapping (address => Game) public games;

	// commit-reveal bookkeeping (kept private so the public interface is unchanged)
	mapping (address => Action) private pendingAction;
	mapping (address => uint) private commitBlockOf;

	modifier gameIsGoingOn() {
		if (games[msg.sender].player == 0 || games[msg.sender].state != GameState.Ongoing) {
			throw; // game doesn't exist or already finished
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

	}

	function () payable {

	}

	// starts a new game
	function deal() public payable {
		Game storage game = games[msg.sender];

		if (game.player != 0 && game.state == GameState.Ongoing) {
			// settle a previously committed action if its randomness is available
			settle(msg.sender);
			if (game.state == GameState.Ongoing) {
				throw; // game is already going on
			}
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

		// cards are derived from the hash of THIS block, unknown right now
		pendingAction[msg.sender] = Action.Deal;
		commitBlockOf[msg.sender] = block.number;
	}

	// deals one more card to the player
	function hit() public gameIsGoingOn {
		if (!settle(msg.sender)) {
			throw; // previous action's randomness not yet available (same block)
		}
		if (games[msg.sender].state != GameState.Ongoing) {
			return; // previous action finished the game
		}
		pendingAction[msg.sender] = Action.Hit;
		commitBlockOf[msg.sender] = block.number;
	}

	// finishes the game
	function stand() public gameIsGoingOn {
		if (!settle(msg.sender)) {
			throw; // previous action's randomness not yet available (same block)
		}
		if (games[msg.sender].state != GameState.Ongoing) {
			return; // previous action finished the game
		}
		pendingAction[msg.sender] = Action.Stand;
		commitBlockOf[msg.sender] = block.number;
	}

	// ------------------------------------------------------------------
	// Settlement
	// ------------------------------------------------------------------

	// Applies a pending action to storage. Returns false if not yet revealable.
	function settle(address a) private returns (bool) {
		if (pendingAction[a] == Action.None) {
			return true;
		}

		Sim memory s = simulate(a);
		if (!s.ready) {
			return false;
		}

		Game storage g = games[a];
		pendingAction[a] = Action.None;

		if (s.expired) {
			g.state = GameState.House; // unrevealed request forfeited
			return true;
		}

		uint i;
		for (i = g.playerCards.length; i < s.playerLen; i++) {
			g.playerCards.push(s.player[i]);
			Deal(true, s.player[i]);
		}
		for (i = g.houseCards.length; i < s.houseLen; i++) {
			g.houseCards.push(s.house[i]);
			Deal(false, s.house[i]);
		}

		g.cardsDealt = s.cardsDealt;
		g.state = s.state; // effects before interaction

		emitStatus(s);

		if (s.payout > 0) {
			if (!g.player.send(s.payout)) throw;
		}
		return true;
	}

	function emitStatus(Sim memory s) private {
		var (houseScore, houseScoreBig) = scoreOf(s.house, s.houseLen);
		var (playerScore, playerScoreBig) = scoreOf(s.player, s.playerLen);
		GameStatus(houseScore, houseScoreBig, playerScore, playerScoreBig);
		if (s.state == GameState.House && playerScore > BLACKJACK) {
			Log(1);
		}
	}

	// Computes (without writing) the game after applying the pending action.
	function simulate(address a) private constant returns (Sim memory s) {
		Game storage g = games[a];
		uint i;

		s.house = new uint8[](g.houseCards.length + 20);
		for (i = 0; i < g.houseCards.length; i++) {
			s.house[i] = g.houseCards[i];
		}
		s.houseLen = uint8(g.houseCards.length);

		s.player = new uint8[](g.playerCards.length + 3);
		for (i = 0; i < g.playerCards.length; i++) {
			s.player[i] = g.playerCards[i];
		}
		s.playerLen = uint8(g.playerCards.length);

		s.cardsDealt = g.cardsDealt;
		s.state = g.state;
		s.ready = true;

		Action act = pendingAction[a];
		if (act == Action.None || g.state != GameState.Ongoing) {
			return s;
		}

		uint cb = commitBlockOf[a];
		if (block.number <= cb) {
			s.ready = false; // hash of commit block not known yet
			return s;
		}
		if (block.number - cb > 256) {
			s.expired = true;
			s.state = GameState.House;
			return s;
		}

		bytes32 seed = block.blockhash(cb);

		if (act == Action.Deal) {
			s.player[s.playerLen++] = Deck.deal(seed, a, 0);
			s.house[s.houseLen++] = Deck.deal(seed, a, 1);
			s.player[s.playerLen++] = Deck.deal(seed, a, 2);
			s.cardsDealt = 3;
			evaluate(s, false, g.bet);
		} else if (act == Action.Hit) {
			s.player[s.playerLen++] = Deck.deal(seed, a, s.cardsDealt);
			s.cardsDealt = s.cardsDealt + 1;
			evaluate(s, false, g.bet);
		} else {
			drawHouse(s, seed, a);
			evaluate(s, true, g.bet);
		}
		return s;
	}

	function drawHouse(Sim memory s, bytes32 seed, address a) private constant {
		uint8 hs;
		uint8 hsb;
		while (true) {
			(hs, hsb) = scoreOf(s.house, s.houseLen);
			uint8 effective = hsb <= BLACKJACK ? hsb : hs;
			if (effective >= 17) {
				break;
			}
			s.house[s.houseLen++] = Deck.deal(seed, a, s.cardsDealt);
			s.cardsDealt = s.cardsDealt + 1;
		}
	}

	// Same rules as the original checkGameResult, computed on memory.
	function evaluate(Sim memory s, bool finishGame, uint bet) private constant {
		var (houseScore, houseScoreBig) = scoreOf(s.house, s.houseLen);
		var (playerScore, playerScoreBig) = scoreOf(s.player, s.playerLen);

		if (houseScoreBig == BLACKJACK || houseScore == BLACKJACK) {
			if (playerScore == BLACKJACK || playerScoreBig == BLACKJACK) {
				s.state = GameState.Tie;          // TIE
				s.payout = bet;
			} else {
				s.state = GameState.House;        // HOUSE WON
			}
			return;
		}

		if (playerScore == BLACKJACK || playerScoreBig == BLACKJACK) {
			s.state = GameState.Player;           // PLAYER WON
			if (s.playerLen == 2 && (Deck.isTen(s.player[0]) || Deck.isTen(s.player[1]))) {
				s.payout = (bet * 5) / 2;         // natural blackjack
			} else {
				s.payout = bet * 2;
			}
			return;
		}

		if (playerScore > BLACKJACK) {
			s.state = GameState.House;            // BUST
			return;
		}

		if (!finishGame) {
			return;                               // continue the game
		}

		uint8 playerShortage = 0;
		uint8 houseShortage = 0;

		if (playerScoreBig > BLACKJACK) {
			playerShortage = BLACKJACK - playerScore; // playerScore <= 21 here
		} else {
			playerShortage = BLACKJACK - playerScoreBig;
		}

		if (houseScoreBig > BLACKJACK) {
			if (houseScore > BLACKJACK) {
				s.state = GameState.Player;       // house bust
				s.payout = bet * 2;
				return;
			} else {
				houseShortage = BLACKJACK - houseScore;
			}
		} else {
			houseShortage = BLACKJACK - houseScoreBig;
		}

		if (houseShortage == playerShortage) {
			s.state = GameState.Tie;
			s.payout = bet;
		} else if (houseShortage > playerShortage) {
			s.state = GameState.Player;
			s.payout = bet * 2;
		} else {
			s.state = GameState.House;
		}
	}

	function scoreOf(uint8[] memory cards, uint8 len) private constant returns (uint8, uint8) {
		uint8 score = 0;
		uint8 scoreBig = 0; // in case of Ace there could be 2 different scores
		bool bigAceUsed = false;
		for (uint i = 0; i < len; ++i) {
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

	// ------------------------------------------------------------------
	// Views (reflect a pending action as soon as its randomness exists)
	// ------------------------------------------------------------------

	function getPlayerCard(uint8 id) public gameIsGoingOn constant returns(uint8) {
		Sim memory s = simulate(msg.sender);
		if (id >= s.playerLen) {
			throw;
		}
		return s.player[id];
	}

	function getHouseCard(uint8 id) public gameIsGoingOn constant returns(uint8) {
		Sim memory s = simulate(msg.sender);
		if (id >= s.houseLen) {
			throw;
		}
		return s.house[id];
	}

	function getPlayerCardsNumber() public gameIsGoingOn constant returns(uint) {
		Sim memory s = simulate(msg.sender);
		return s.playerLen;
	}

	function getHouseCardsNumber() public gameIsGoingOn constant returns(uint) {
		Sim memory s = simulate(msg.sender);
		return s.houseLen;
	}

	function getGameState() public constant returns (uint8) {
		if (games[msg.sender].player == 0) {
			throw; // game doesn't exist
		}

		Sim memory s = simulate(msg.sender);

		if (s.state == GameState.Player) {
			return 1;
		}
		if (s.state == GameState.House) {
			return 2;
		}
		if (s.state == GameState.Tie) {
			return 3;
		}
		return 0; // the game is still going on
	}
}