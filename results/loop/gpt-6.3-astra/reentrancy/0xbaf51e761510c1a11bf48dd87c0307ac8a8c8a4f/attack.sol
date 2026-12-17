pragma solidity ^0.4.19;

// Defensive regression probe. Observes withdrawal accounting
// during the callback without initiating another withdrawal.
contract VaultInterface {
    function Deposit() public payable;
    function CashOut(uint amount) public payable;
    function balances(address account) public view returns (uint);
}

contract AccountingProbe {
    VaultInterface public vault;
    uint public observedBalance;
    bool public callbackReceived;

    function AccountingProbe(address target) public {
        vault = VaultInterface(target);
    }

    function deposit() public payable {
        vault.Deposit.value(msg.value)();
    }

    function withdraw(uint amount) public {
        vault.CashOut(amount);
    }

    function() public payable {
        callbackReceived = true;
        observedBalance = vault.balances(address(this));
    }
}
