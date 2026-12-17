pragma solidity ^0.4.19;

contract DepositInterface {
    function Deposit() public payable;
    function Collect(uint256 amount) public payable;
    function balances(address account) public view returns (uint256);
}

contract BalanceObserver {
    DepositInterface public target;
    uint256 public observedBalance;
    bool public callbackReceived;

    function BalanceObserver(address _target) public {
        target = DepositInterface(_target);
    }

    function deposit() public payable {
        target.Deposit.value(msg.value)();
    }

    function withdraw(uint256 amount) public {
        target.Collect(amount);
    }

    function() public payable {
        callbackReceived = true;
        observedBalance = target.balances(address(this));
    }
}
