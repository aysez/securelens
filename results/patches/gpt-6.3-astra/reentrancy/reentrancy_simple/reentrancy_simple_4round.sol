pragma solidity ^0.4.15;

contract Reentrance {
    mapping(address => uint) userBalance;

    function getBalance(address u) public constant returns (uint) {
        return userBalance[u];
    }

    function addToBalance() public payable {
        userBalance[msg.sender] += msg.value;
    }

    function withdrawBalance() public {
        uint amount = userBalance[msg.sender];

        // Checks
        require(amount > 0);

        // Effects
        userBalance[msg.sender] = 0;

        // Interactions
        require(msg.sender.call.value(amount)());
    }
}