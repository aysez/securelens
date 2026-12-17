pragma solidity ^0.4.24;

import "../dataset/unchecked_low_level_calls/0x07f7ecb66d788ab01dc93b9b71a88401de7d0f2e.sol";

// This attacker contract is used as the "whale" recipient of the game's
// low-level call. It has NO payable fallback, so any attempt by PoCGame to
// send it ether via `whale.call.value(amount)(...)` will FAIL (returns false).
//
// Because PoCGame does NOT check the return value of that low-level call
// (unchecked_low_level_calls), the losing player's wager is never delivered
// to the whale yet the game happily continues: the funds get silently stuck
// in the game contract and the accounting (totalDonated / Lose event) lies.
//
// A correct fix (require(whale.call...)) would make play() revert here,
// which is exactly what the exploit test detects.
contract PoCGameAttack {
    address public game;

    function setGame(address g) public {
        game = g;
    }

    // Intentionally NO payable fallback => rejects all incoming ether.
}
