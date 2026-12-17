pragma solidity ^0.4.24;

contract MockReceiver {
    uint256 public received;

    function accept() public payable {
        received += msg.value;
    }
}
