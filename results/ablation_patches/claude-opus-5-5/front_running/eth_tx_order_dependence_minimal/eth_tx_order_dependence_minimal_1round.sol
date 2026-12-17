pragma solidity ^0.4.16;

contract EthTxOrderDependenceMinimal {
    address public owner;
    bool public claimed;
    uint public reward;

    function EthTxOrderDependenceMinimal() public {
        owner = msg.sender;
    }

    function setReward() public payable {
        require(!claimed);
        require(msg.sender == owner);
        // Anti-front-running: the owner can never lower the reward of a pending
        // claim. A claimer always receives at least the reward they observed.
        require(msg.value >= reward);

        // Effects before interaction
        uint oldReward = reward;
        reward = msg.value;

        // Refund the previous reward to the owner
        owner.transfer(oldReward);
    }

    function claimReward(uint256 submission) public {
        require(!claimed);
        require(submission < 10);

        // Effects before interaction
        claimed = true;
        uint amount = reward;

        msg.sender.transfer(amount);
    }
}
```

## Notes for the regression tests

* **Normal flow still works.** The owner calls `setReward{value: X}`, a user calls `claimReward(n)` with `n < 10`, and the user receives `X`. After that, `claimed == true` and later calls to either function revert.
* **The attack is blocked.** A user's claim is pending at reward `X`, and the owner tries `setReward{value: Y}