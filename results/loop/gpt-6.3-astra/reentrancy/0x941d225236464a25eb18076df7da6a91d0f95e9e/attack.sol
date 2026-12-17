pragma solidity ^0.4.19;

contract FundInterface {
    function Deposit() public payable;
    function CashOut(uint256 amount) public;
    function balances(address account) public view returns (uint256);
}

contract WithdrawalProbe {
    FundInterface public fund;
    uint256 public balanceDuringCallback;
    uint256 public received;
    bool public callbackObserved;

    constructor(address target) public {
        fund = FundInterface(target);
    }

    function deposit() external payable {
        fund.Deposit.value(msg.value)();
    }

    function withdraw(uint256 amount) external {
        fund.CashOut(amount);
    }

    function() external payable {
        callbackObserved = true;
        balanceDuringCallback = fund.balances(address(this));
        received += msg.value;
    }
}
