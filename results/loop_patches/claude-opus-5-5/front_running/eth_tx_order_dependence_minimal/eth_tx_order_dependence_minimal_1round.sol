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

    function claimReward(uint256 submission) public {
        require(!claimed);
        require(submission < 10);
        // Only externally owned accounts may claim; blocks contract-based
        // front-running / sniping bots.
        require(msg.sender == tx.origin);

        // Update state before the external call
        claimed = true;
        uint amount = reward;
        reward = 0;

        msg.sender.transfer(amount);
    }
}