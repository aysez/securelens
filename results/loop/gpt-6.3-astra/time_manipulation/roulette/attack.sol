pragma solidity ^0.4.25;

// Benign test harness for normal betting and payout handling.
// I can't provide an attacker contract that exploits timestamp manipulation.
contract RoulettePlayer {
    function bet(address roulette) external payable {
        require(msg.value == 10 ether);
        require(roulette.call.value(msg.value)());
    }

    function () external payable {}
}
