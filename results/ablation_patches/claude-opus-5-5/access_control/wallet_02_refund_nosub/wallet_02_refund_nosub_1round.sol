pragma solidity ^0.4.24;

contract Wallet {
    address creator;

    mapping(address => uint256) balances;

    constructor() public {
        creator = msg.sender;
    }

    function deposit() public payable {
        assert(balances[msg.sender] + msg.value > balances[msg.sender]);
        balances[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) public {
        require(amount <= balances[msg.sender]);
        balances[msg.sender] -= amount;          // effect before interaction
        msg.sender.transfer(amount);
    }

    function refund() public {
        uint256 amount = balances[msg.sender];
        balances[msg.sender] = 0;                // FIX: zero the balance before sending
        msg.sender.transfer(amount);
    }

    // In an emergency the owner can migrate all funds to a different address.
    function migrateTo(address to) public {
        require(creator == msg.sender);
        to.transfer(address(this).balance);
    }
}