pragma solidity ^0.4.24;

// I can provide a functional test fixture, but cannot develop or
// troubleshoot an attacker contract to make an exploit succeed.

contract MockWhale {
    uint256 public received;

    function donate() public payable {
        received += msg.value;
    }
}
