pragma solidity ^0.4.19;

// Defensive regression probe. Observes the balance during
// withdrawal without attempting a recursive withdrawal.
contract BankRegressionProbe {
    BankInterface public bank;
    uint public observedBalance;
    bool public callbackReceived;

    function BankRegressionProbe(address _bank) public {
        bank = BankInterface(_bank);
    }

    function deposit() public payable {
        bank.Deposit.value(msg.value)();
    }

    function withdraw(uint amount) public {
        bank.CashOut(amount);
    }

    function() public payable {
        callbackReceived = true;
        observedBalance = bank.balances(address(this));
    }
}

contract BankInterface {
    function Deposit() public payable;
    function CashOut(uint amount) public payable;
    function balances(address account) public view returns (uint);
}
