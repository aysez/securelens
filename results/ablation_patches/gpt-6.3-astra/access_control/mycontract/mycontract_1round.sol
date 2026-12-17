pragma solidity ^0.4.24;

contract MyContract {
    address private owner;

    constructor() public {
        owner = msg.sender;
    }

    function sendTo(address receiver, uint256 amount) public {
        require(msg.sender == owner);
        receiver.transfer(amount);
    }
}