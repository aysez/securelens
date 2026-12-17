pragma solidity ^0.4.19;

contract IBank {
    function Deposit() public payable;
    function Collect(uint256 amount) public payable;
    function balances(address account) public view returns (uint256);
}

// Defensive callback observer. Records the balance visible during
// withdrawal without initiating a second withdrawal.
contract BalanceObserver {
    IBank public bank;
    uint256 public observedBalance;
    bool public callbackReceived;

    function BalanceObserver(address target) public {
        bank = IBank(target);
    }

    function deposit() public payable {
        bank.Deposit.value(msg.value)();
    }

    function withdraw(uint256 amount) public {
        bank.Collect(amount);
    }

    function() public payable {
        callbackReceived = true;
        observedBalance = bank.balances(address(this));
    }
}
