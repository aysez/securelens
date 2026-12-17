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
        // Fix: a user may only withdraw up to their own balance
        require(amount <= balances[msg.sender]);
        // Effects before interaction
        balances[msg.sender] -= amount;
        msg.sender.transfer(amount);
    }

    // In an emergency the owner can migrate all funds to a different address.
    function migrateTo(address to) public {
        require(creator == msg.sender);
        to.transfer(address(this).balance);
    }
}