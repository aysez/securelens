pragma solidity ^0.4.24;

import "../dataset/arithmetic/integer_overflow_mapping_sym_1.sol";

contract IntegerOverflowMappingSym1Attack {
    IntegerOverflowMappingSym1 public target;

    constructor(address _target) public {
        target = IntegerOverflowMappingSym1(_target);
    }

    // Trigger a single-transaction underflow on an entry that is still zero.
    // map[k] starts at 0; subtracting v > 0 wraps around to a huge value.
    function attack(uint256 k, uint256 v) public {
        target.init(k, v);
    }
}
