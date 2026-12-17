pragma solidity ^0.4.24;

contract MyContract {
    address private owner;

    constructor() public {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Unauthorized access");
        _;
    }

    function sendTo(address receiver, uint256 amount) public onlyOwner {
        require(receiver != address(0), "Invalid receiver");
        require(amount <= address(this).balance, "Insufficient balance");

        receiver.transfer(amount);
    }
}