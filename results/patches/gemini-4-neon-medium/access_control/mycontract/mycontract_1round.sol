pragma solidity ^0.4.24;

contract MyContract {

    address public owner;

    constructor() public {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Caller is not the owner");
        _;
    }

    function sendTo(address receiver, uint amount) public onlyOwner {
        require(receiver != address(0), "Invalid receiver address");
        receiver.transfer(amount);
    }

}