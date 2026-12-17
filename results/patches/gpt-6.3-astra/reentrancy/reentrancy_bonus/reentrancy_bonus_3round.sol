pragma solidity ^0.4.24;

contract Reentrancy_bonus {

    mapping(address => bool) private claimedBonus;
    mapping(address => uint256) private rewardsForA;

    function withdrawReward(address recipient) public {
        require(recipient == msg.sender, "Unauthorized recipient");

        uint256 amountToWithdraw = rewardsForA[recipient];
        require(amountToWithdraw > 0, "No rewards available");

        // Effects before external interaction
        rewardsForA[recipient] = 0;

        // Transfer only to the caller
        require(msg.sender.call.value(amountToWithdraw)(""), "Transfer failed");
    }

    function getFirstWithdrawalBonus(address recipient) public {
        require(recipient == msg.sender, "Unauthorized recipient");
        require(!claimedBonus[recipient], "Bonus already claimed");

        // Update state before making any external call
        claimedBonus[recipient] = true;
        rewardsForA[recipient] = 100;

        withdrawReward(recipient);
    }
}