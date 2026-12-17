pragma solidity ^0.4.9;

// I can provide a defensive test harness, but not an attacker
// contract that exploits predictable randomness to obtain payouts.

contract BlackJackTestHarness {
    function () public payable {}
}
