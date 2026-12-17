pragma solidity ^0.4.16;

contract EthTxOrderDependenceMinimal {
    address public owner;
    bool public claimed;
    uint256 public reward;

    function EthTxOrderDependenceMinimal() public {
        owner = msg.sender;
    }

    function setReward() public payable {
        require(msg.sender == owner);
        require(!claimed);

        uint256 previousReward = reward;
        reward = msg.value;

        if (previousReward > 0) {
            owner.transfer(previousReward);
        }
    }

    function claimReward(uint256 submission, uint256 expectedReward) public {
        require(!claimed);
        require(submission < 10);
        require(reward == expectedReward);
        require(reward > 0);

        claimed = true;
        reward = 0;

        msg.sender.transfer(expectedReward);
    }
}