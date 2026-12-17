pragma solidity ^0.4.2;

contract OddsAndEvens {

  struct Player {
    address addr;
    uint number;
  }

  Player[2] public players;         //public only for debug purpose

  uint[2] private secretNumbers;
  uint8 tot;
  uint private roundNonce;
  address owner;
  uint private ownerProfit;

  function OddsAndEvens() {
    owner = msg.sender;
  }

  function play(uint number) payable {
    if (msg.value != 1 ether) throw;
    players[tot] = Player(msg.sender, 0);
    secretNumbers[tot] = uint(sha3(number, msg.sender, block.blockhash(block.number - 1), block.timestamp, roundNonce, tot));
    tot++;

    if (tot == 2) andTheWinnerIs();
  }

  function andTheWinnerIs() private {
    address p0 = players[0].addr;
    address p1 = players[1].addr;
    uint n0 = secretNumbers[0];
    uint n1 = secretNumbers[1];

    delete players;
    delete secretNumbers;
    tot = 0;
    roundNonce++;
    ownerProfit += 200 finney;

    uint rand = uint(sha3(n0, n1, p0, p1, block.blockhash(block.number - 1), block.timestamp, roundNonce));
    bool res;
    if (rand % 2 == 0) {
      res = p0.send(1800 finney);
    } else {
      res = p1.send(1800 finney);
    }
    if (!res) throw;
  }

  function getProfit() {
    if (msg.sender != owner) throw;
    uint amount = ownerProfit;
    ownerProfit = 0;
    if (amount > 0) {
      if (!msg.sender.send(amount)) {
        ownerProfit = amount;
        throw;
      }
    }
  }

}