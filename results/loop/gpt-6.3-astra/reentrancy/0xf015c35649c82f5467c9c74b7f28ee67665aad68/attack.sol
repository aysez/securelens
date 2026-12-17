pragma solidity ^0.4.25;

// Passive receiver for defensive withdrawal-order regression testing.
interface IBank {
    function Put(uint _unlockTime) external payable;
    function Collect(uint _am) external payable;
    function Acc(address account) external view returns (uint, uint);
}

contract WithdrawalProbe {
    IBank public bank;
    uint public observedBalance;
    uint public received;
    uint public callbacks;

    constructor(address target) public {
        bank = IBank(target);
    }

    function deposit() public payable {
        bank.Put.value(msg.value)(0);
    }

    function withdraw(uint amount) public {
        bank.Collect(amount);
    }

    function() external payable {
        uint balance;
        (, balance) = bank.Acc(address(this));
        observedBalance = balance;
        received += msg.value;
        callbacks += 1;
    }
}
