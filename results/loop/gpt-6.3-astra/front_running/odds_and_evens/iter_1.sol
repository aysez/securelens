pragma solidity ^0.4.2;

contract OddsAndEvens {

    struct Player {
        address addr;
        uint number;
    }

    Player[2] private registeredPlayers;

    uint8 tot;
    address owner;

    function OddsAndEvens() public {
        owner = msg.sender;
    }

    function players(uint index)
        public
        constant
        returns (address addr, uint number)
    {
        return (registeredPlayers[index].addr, 0);
    }

    function play(uint number) public payable {
        if (msg.value != 1 ether) throw;

        registeredPlayers[tot] = Player(msg.sender, number);
        tot++;

        if (tot == 2) {
            andTheWinnerIs();
        }
    }

    function andTheWinnerIs() private {
        address winner;

        if (
            registeredPlayers[0].number % 2 ==
            registeredPlayers[1].number % 2
        ) {
            winner = registeredPlayers[0].addr;
        } else {
            winner = registeredPlayers[1].addr;
        }

        delete registeredPlayers;
        tot = 0;

        if (!winner.send(1800 finney)) throw;
    }

    function getProfit() public {
        if (msg.sender != owner) throw;

        uint reserved = uint(tot) * 1 ether;
        uint available = this.balance - reserved;

        if (!msg.sender.send(available)) throw;
    }
}