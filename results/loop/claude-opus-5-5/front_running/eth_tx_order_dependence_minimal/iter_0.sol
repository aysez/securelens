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

        // Update state before the external call
        uint oldReward = reward;
        reward = msg.value;
        owner.transfer(oldReward);
    }

    // The caller states the reward they expect. If the owner changes the reward
    // before this transaction is mined, the claim reverts instead of paying a
    // different amount.
    function claimReward(uint256 submission, uint256 expectedReward) public {
        require(!claimed);
        require(submission < 10);
        require(reward == expectedReward);   // stops the reward being changed first

        // Update state before the external call
        claimed = true;
        uint amount = reward;
        reward = 0;

        msg.sender.transfer(amount);
    }
}