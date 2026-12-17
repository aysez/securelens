pragma solidity ^0.4.23;

contract keepMyEther {
    mapping(address => uint256) public balances;

    function () public payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() public {
        uint256 amount = balances[msg.sender];
        require(amount > 0, "Insufficient balance");

        // Update state before the external call.
        balances[msg.sender] = 0;

        // Check the return value and revert on failure.
        require(msg.sender.call.value(amount)(), "Transfer failed");
    }
}