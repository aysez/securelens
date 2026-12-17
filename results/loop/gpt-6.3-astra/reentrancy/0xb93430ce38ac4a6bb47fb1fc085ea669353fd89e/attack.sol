pragma solidity ^0.4.19;

// Defensive regression probe. Observes callback-time accounting
// without initiating a recursive withdrawal.
contract PrivateBankInterface {
    function Deposit() public payable;
    function CashOut(uint256 amount) public;
    function balances(address account) public view returns (uint256);
}

contract AccountingProbe {
    PrivateBankInterface public bank;
    uint256 public observedBalance;
    bool public callbackReceived;

    function AccountingProbe(address target) public {
        bank = PrivateBankInterface(target);
    }

    function deposit() public payable {
        bank.Deposit.value(msg.value)();
    }

    function withdraw(uint256 amount) public {
        bank.CashOut(amount);
    }

    function() public payable {
        callbackReceived = true;
        observedBalance = bank.balances(address(this));
    }
}
