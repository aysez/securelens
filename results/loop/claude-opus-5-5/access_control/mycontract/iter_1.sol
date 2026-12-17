pragma solidity ^0.4.24;

contract MyContract {

    address owner;

    function MyContract() public {
        owner = msg.sender;
    }

    function sendTo(address receiver, uint amount) public {
        // Fixed: authenticate the immediate caller, not the transaction originator
        require(msg.sender == owner);
        receiver.transfer(amount);
    }

}