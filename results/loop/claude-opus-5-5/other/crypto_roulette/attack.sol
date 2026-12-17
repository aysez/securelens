pragma solidity ^0.4.24;

import "../dataset/other/crypto_roulette.sol";

// Proof-of-concept attacker for the CryptoRoulette honeypot.
//
// The contract stores a "secret number" (slot 0) that is derived from block
// data and therefore predictable. A naive/correct implementation of play()
// would let a player who supplies the correct number win the whole pot.
//
// Because of the uninitialized storage pointer bug (`Game game;`), every call
// to play() overwrites secretNumber (slot 0) with msg.sender's address BEFORE
// the winning comparison is evaluated, so a correct guess can never win and the
// player's bet is swallowed by the contract.
//
// This attacker simply forwards a (provably correct) guess into play() and
// records whether it actually received a payout.
contract CryptoRouletteAttacker {
    CryptoRoulette public target;
    bool public won;

    constructor(address _target) public payable {
        target = CryptoRoulette(_target);
    }

    // `guess` is the current (predicted) secret number, computed off-chain the
    // exact same way shuffle() did. On a correct contract this wins the pot; on
    // the vulnerable contract the storage-pointer bug makes it lose.
    function attack(uint256 guess) public returns (bool) {
        uint256 pre = address(this).balance;
        target.play.value(0.1 ether)(guess);
        won = address(this).balance > pre; // true only if we were paid the pot
        return won;
    }

    function() public payable {}
}
