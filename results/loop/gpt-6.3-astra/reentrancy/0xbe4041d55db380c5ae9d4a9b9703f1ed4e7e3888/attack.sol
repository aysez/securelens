pragma solidity ^0.4.19;

interface IMoneyBox {
    function Put(uint _lockTime) external payable;
    function Collect(uint _am) external payable;
    function Acc(address _holder) external view returns (uint, uint);
}

// Defensive probe that observes accounting during a withdrawal.
// It never initiates a nested withdrawal.
contract AccountingProbe {
    IMoneyBox public box;
    uint public observedBalance;
    uint public received;
    bool public callbackObserved;

    function AccountingProbe(address _box) public {
        box = IMoneyBox(_box);
    }

    function deposit() public payable {
        box.Put.value(msg.value)(0);
    }

    function withdraw(uint amount) public {
        box.Collect(amount);
    }

    function() public payable {
        uint unlockTime;
        uint balance;
        (unlockTime, balance) = box.Acc(address(this));
        observedBalance = balance;
        received += msg.value;
        callbackObserved = true;
    }
}
