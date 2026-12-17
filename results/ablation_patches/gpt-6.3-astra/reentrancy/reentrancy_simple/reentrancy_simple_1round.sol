pragma solidity ^0.4.15;

contract Reentrance {
    mapping(address => uint) private userBalance;
    mapping(address => bool) private withdrawing;

    function getBalance(address u) public constant returns (uint) {
        return userBalance[u];
    }

    function addToBalance() public payable {
        userBalance[msg.sender] += msg.value;
    }

    function withdrawBalance() public {
        require(!withdrawing[msg.sender]);
        withdrawing[msg.sender] = true;

        uint amount = userBalance[msg.sender];
        userBalance[msg.sender] = 0;

        require(msg.sender.call.value(amount)());

        withdrawing[msg.sender] = false;
    }
}