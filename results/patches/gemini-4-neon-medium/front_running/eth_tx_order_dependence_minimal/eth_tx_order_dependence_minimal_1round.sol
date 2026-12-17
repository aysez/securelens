pragma solidity ^0.4.16;

contract EthTxOrderDependenceMinimal {
    address public owner;
    bool public claimed;
    uint256 public reward;

    mapping(address => bytes32) public commits;
    mapping(address => uint256) public commitBlock;

    function EthTxOrderDependenceMinimal() public {
        owner = msg.sender;
    }

    // Reward can only be funded once and cannot be reduced or withdrawn by the owner
    function setReward() public payable {
        require(!claimed);
        require(msg.sender == owner);
        require(reward == 0);
        require(msg.value > 0);

        reward = msg.value;
    }

    // Step 1: Commit to keccak256(msg.sender, submission, salt)
    function commitSolution(bytes32 commitment) public {
        require(!claimed);
        require(reward > 0);
        require(commitment != 0);

        commits[msg.sender] = commitment;
        commitBlock[msg.sender] = block.number;
    }

    // Step 2: Reveal in a subsequent block to claim the reward
    function claimReward(uint256 submission, bytes32 salt) public {
        require(!claimed);
        require(reward > 0);
        require(commits[msg.sender] != 0);
        require(block.number > commitBlock[msg.sender]);
        require(keccak256(msg.sender, submission, salt) == commits[msg.sender]);
        require(submission < 10);

        // Checks-Effects-Interactions: update state before transferring ETH
        uint256 payout = reward;
        claimed = true;
        reward = 0;

        msg.sender.transfer(payout);
    }
}