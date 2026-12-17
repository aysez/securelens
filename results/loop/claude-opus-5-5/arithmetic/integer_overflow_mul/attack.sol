pragma solidity ^0.4.24;

import "../dataset/arithmetic/integer_overflow_mul.sol";

contract IntegerOverflowMulAttack {
    IntegerOverflowMul public target;

    constructor(address _target) public {
        target = IntegerOverflowMul(_target);
    }

    // Trigger a multiplication overflow so that count wraps around to a
    // small value even though we "multiplied" by a huge number.
    function attack(uint256 input) public {
        target.run(input);
    }
}
