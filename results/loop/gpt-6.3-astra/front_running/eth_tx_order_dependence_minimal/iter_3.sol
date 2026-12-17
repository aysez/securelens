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
        require(reward == 0);

        reward = msg.value;
    }

    function claimReward(uint256 submission) public {
        require(!claimed);
        require(submission < 10);
        require(reward > 0);

        uint256 payout = reward;
        claimed = true;
        reward = 0;

        msg.sender.transfer(payout);
    }
}