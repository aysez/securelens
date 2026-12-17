pragma solidity ^0.4.23;

contract keepMyEther {
    mapping(address => uint256) public balances;

    function () payable public {
        balances[msg.sender] += msg.value;
    }

    function withdraw() public {
        uint256 amount = balances[msg.sender];

        // Effects: zero the balance BEFORE the external call (Checks-Effects-Interactions),
        // so re-entrant calls cannot withdraw the same funds again.
        balances[msg.sender] = 0;

        // Interaction: check the low-level call's return value.
        // On failure the whole transaction reverts, including the balance reset above,
        // so the user's funds are not lost.
        require(msg.sender.call.value(amount)());
    }
}