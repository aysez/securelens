pragma solidity ^0.4.19;

// Passive regression probe. Records the balance visible during payment
// without initiating another withdrawal.

interface IBankSafe {
    function Deposit() external payable;
    function Collect(uint256 amount) external;
    function balances(address account) external view returns (uint256);
}

contract BalanceProbe {
    IBankSafe public bank;
    uint256 public observedBalance;
    uint256 public received;
    bool public callbackObserved;

    constructor(address target) public {
        bank = IBankSafe(target);
    }

    function deposit() external payable {
        bank.Deposit.value(msg.value)();
    }

    function withdraw(uint256 amount) external {
        bank.Collect(amount);
    }

    function() external payable {
        callbackObserved = true;
        observedBalance = bank.balances(address(this));
        received += msg.value;
    }
}
