pragma solidity ^0.4.16;

// Benign participant for functional regression testing.
// I can provide defensive tests, but not an attacker contract
// designed to manipulate the raffle outcome.
contract RaffleParticipant {
    function () public payable {}
}
