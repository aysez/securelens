pragma solidity ^0.4.24;

contract OddsAndEvens {

  struct Player {
    address addr;
    uint number;   // kept for interface compatibility; never holds the live choice
  }

  // Public getter kept (same signature: players(uint) -> (address, uint)).
  // The live choices are NOT stored here, so other contracts can't read them.
  Player[2] public players;

  // Actual choices, kept in non-public storage.
  uint[2] private choices;

  uint8 tot;
  address owner;

  constructor() public {
    owner = msg.sender;
  }

  function play(uint number) public payable {
    if (msg.value != 1 ether) revert();
    // Anti-front-running: a contract must not be able to read the opponent's
    // choice and react to it atomically inside the same transaction.
    require(msg.sender == tx.origin);

    players[tot] = Player(msg.sender, 0);
    choices[tot] = number;
    tot++;

    if (tot == 2) andTheWinnerIs();
  }

  function andTheWinnerIs() private {
    bool res;
    uint n = choices[0] + choices[1];
    if (n % 2 == 0) {
      res = players[0].addr.send(1800 finney);
    } else {
      res = players[1].addr.send(1800 finney);
    }

    delete players;
    delete choices;
    tot = 0;
  }

  function getProfit() public {
    if (msg.sender != owner) revert();
    // Never take the stake of a player who is still waiting for an opponent.
    uint locked = uint(tot) * 1 ether;
    uint amount = address(this).balance > locked ? address(this).balance - locked : 0;
    bool res = msg.sender.send(amount);
  }
}