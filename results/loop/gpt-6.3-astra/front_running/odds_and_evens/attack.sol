// I can provide a defensive exposure check, but cannot implement
// an attacker contract that exploits transaction ordering.

pragma solidity ^0.4.2;

contract TestPlayer {
    function() payable {}

    function participate(address game, uint number) payable {
        if (msg.value != 1 ether) throw;
        Game(game).play.value(msg.value)(number);
    }
}

contract Game {
    function play(uint number) payable;
}
