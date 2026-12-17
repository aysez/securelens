pragma solidity ^0.4.24;

contract Wallet {
    address private creator;

    mapping(address => uint256) private balances;

    constructor() public {
        creator = msg.sender;
    }

    function deposit() public payable {
        require(msg.value > 0);
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        balances[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) public {
        require(amount <= balances[msg.sender]);

        balances[msg.sender] -= amount;
        msg.sender.transfer(amount);
    }

    function migrateTo(address to) public {
        require(msg.sender == creator);
        require(to != address(0));

        to.transfer(address(this).balance);
    }
}