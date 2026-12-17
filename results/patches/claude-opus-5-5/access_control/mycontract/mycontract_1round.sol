pragma solidity ^0.4.24;

contract MyContract {

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner, "Caller is not the owner");
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    // Allow the contract to receive ETH
    function () public payable {}

    // Only the owner can withdraw, and funds can only go to the owner
    function withdraw(uint amount) public onlyOwner {
        require(amount <= address(this).balance, "Insufficient balance");
        owner.transfer(amount);
    }
}