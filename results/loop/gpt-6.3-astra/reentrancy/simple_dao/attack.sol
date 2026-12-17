pragma solidity ^0.4.2;

// Defensive regression probe. Observes credit during the callback
// without initiating recursive withdrawals.
contract DAOInterface {
    function donate(address to) public payable;
    function withdraw(uint amount) public;
    function credit(address owner) public view returns (uint);
}

contract Attacker {
    DAOInterface public dao;
    uint public observedCredit;
    bool public callbackReceived;

    constructor(address target) public {
        dao = DAOInterface(target);
    }

    function deposit() public payable {
        dao.donate.value(msg.value)(address(this));
    }

    function withdraw(uint amount) public {
        dao.withdraw(amount);
    }

    function() external payable {
        callbackReceived = true;
        observedCredit = dao.credit(address(this));
    }
}
