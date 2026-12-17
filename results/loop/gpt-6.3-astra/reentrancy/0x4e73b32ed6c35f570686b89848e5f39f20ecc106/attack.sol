pragma solidity ^0.4.19;

// Passive regression probe. Records accounting state during payment
// without initiating a recursive withdrawal.
contract CellInterface {
    function Deposit() public payable;
    function Collect(uint amount) public;
    function balances(address account) public view returns (uint);
}

contract AccountingProbe {
    CellInterface public target;
    uint public observedBalance;
    uint public received;

    constructor(address _target) public {
        target = CellInterface(_target);
    }

    function deposit() public payable {
        target.Deposit.value(msg.value)();
    }

    function withdraw(uint amount) public {
        target.Collect(amount);
    }

    function() public payable {
        observedBalance = target.balances(address(this));
        received += msg.value;
    }
}
