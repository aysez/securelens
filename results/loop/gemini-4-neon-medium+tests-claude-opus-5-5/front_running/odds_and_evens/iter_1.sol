pragma solidity ^0.4.2;

contract OddsAndEvens {

  struct Player {
    address addr;
    uint number;
  }

  Player[2] public players;
  uint[2] private secretNumbers;

  uint8 tot;
  address owner;

  function OddsAndEvens() public {
    owner = msg.sender;
  }

  function play(uint number) public payable {
    require(msg.value == 1 ether);
    require(msg.sender == tx.origin);

    players[tot] = Player(msg.sender, 0);
    secretNumbers[tot] = number;
    tot++;

    if (tot == 2) andTheWinnerIs();
  }

  function andTheWinnerIs() private {
    address winner;
    if ((secretNumbers[0] % 2) == (secretNumbers[1] % 2)) {
      winner = players[0].addr;
    } else {
      winner = players[1].addr;
    }

    delete players;
    delete secretNumbers;
    tot = 0;

    bool res = winner.send(1800 finney);
    require(res);
  }

  function getProfit() public {
    require(msg.sender == owner);
    bool res = msg.sender.send(this.balance);
    require(res);
  }
}