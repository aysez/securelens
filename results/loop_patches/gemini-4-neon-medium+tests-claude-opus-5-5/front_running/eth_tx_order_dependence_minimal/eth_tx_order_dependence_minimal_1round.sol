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
        require(reward == 0);
        require(msg.value > 0);

        reward = msg.value;
    }

    function claimReward(uint256 submission) public {
        require(!claimed);
        require(reward > 0);
        require(msg.sender == tx.origin);

        address sender = msg.sender;
        uint256 codeSize;
        assembly {
            codeSize := extcodesize(sender)
        }
        require(codeSize == 0);

        require(submission < 10);

        uint256 payout = reward;
        claimed = true;
        reward = 0;

        msg.sender.transfer(payout);
    }
}