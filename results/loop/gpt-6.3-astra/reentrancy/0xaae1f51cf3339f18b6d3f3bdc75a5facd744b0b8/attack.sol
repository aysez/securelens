pragma solidity ^0.4.19;

// Defensive regression probe. Observes withdrawal accounting
// without initiating a recursive withdrawal.
contract BankInterface {
    function Deposit() public payable;
    function Collect(uint256 amount) public payable;
    function balances(address account) public view returns (uint256);
}

contract BalanceProbe {
    BankInterface public bank;
    uint256 public observedBalance;
    bool public received;

    function BalanceProbe(address target) public {
        bank = BankInterface(target);
    }

    function deposit() public payable {
        bank.Deposit.value(msg.value)();
    }

    function withdraw(uint256 amount) public {
        bank.Collect(amount);
    }

    function() public payable {
        observedBalance = bank.balances(address(this));
        received = true;
    }
}
