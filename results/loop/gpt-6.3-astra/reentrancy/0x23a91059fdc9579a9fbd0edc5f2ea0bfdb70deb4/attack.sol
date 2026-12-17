pragma solidity ^0.4.19;

contract BankInterface {
    function Deposit() public payable;
    function CashOut(uint amount) public;
    function balances(address account) public view returns (uint);
}

contract WithdrawalObserver {
    BankInterface public bank;
    uint public balanceDuringCallback;
    uint public received;

    function WithdrawalObserver(address target) public {
        bank = BankInterface(target);
    }

    function deposit() public payable {
        bank.Deposit.value(msg.value)();
    }

    function withdraw(uint amount) public {
        bank.CashOut(amount);
    }

    function() public payable {
        balanceDuringCallback = bank.balances(address(this));
        received += msg.value;
    }
}
