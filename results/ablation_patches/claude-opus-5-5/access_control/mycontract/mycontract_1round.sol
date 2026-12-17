pragma solidity ^0.4.24;

contract MyContract {

    address owner;

    constructor() public {
        owner = msg.sender;
    }

    function sendTo(address receiver, uint amount) public {
        // Authenticate the immediate caller, not the transaction originator.
        // A malicious intermediary contract can no longer act on the owner's behalf.
        require(msg.sender == owner);
        receiver.transfer(amount);
    }

}