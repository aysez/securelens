pragma solidity ^0.4.24;

// CryptoRoulette
//
// Guess the number secretly stored in the blockchain and win the whole contract balance!
// A new number is randomly chosen after each try.
// To play, call the play() method with the guessed number (1-20).  Bet price: 0.1 ether

contract CryptoRoulette {

    uint256 private secretNumber;
    uint256 public lastPlayed;
    uint256 public betPrice = 0.1 ether;
    address public ownerAddr;

    struct Game {
        address player;
        uint256 number;
    }
    Game[] public gamesPlayed;

    constructor() public {
        ownerAddr = msg.sender;
        shuffle();
    }

    function shuffle() internal {
        // randomly set secretNumber with a value between 1 and 20
        secretNumber = uint8(keccak256(abi.encodePacked(now, blockhash(block.number - 1)))) % 20 + 1;
    }

    function play(uint256 number) payable public {
        // Advertised range is 1-20; the original "<= 10" hid half of it.
        require(msg.value >= betPrice && number <= 20);

        // FIX: explicitly initialised in memory, then copied into the array.
        // No storage pointer aliases slot 0 (secretNumber) / slot 1 (lastPlayed) anymore.
        Game memory game = Game({ player: msg.sender, number: number });
        gamesPlayed.push(game);

        if (number == secretNumber) {
            // win!
            msg.sender.transfer(address(this).balance);
        }

        shuffle();
        lastPlayed = now;
    }

    function kill() public {
        if (msg.sender == ownerAddr && now > lastPlayed + 1 days) {
            selfdestruct(msg.sender);
        }
    }

    function() public payable { }
}