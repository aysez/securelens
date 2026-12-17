pragma solidity ^0.4.24;

contract Reentrancy_bonus{

    mapping (address => uint) private userBalances;
    mapping (address => bool) private claimedBonus;
    mapping (address => uint) private rewardsForA;

    function withdrawReward(address recipient) public {
        uint amountToWithdraw = rewardsForA[recipient];
        // Effects before interaction
        rewardsForA[recipient] = 0;
        // Interaction last
        require(recipient.call.value(amountToWithdraw)());
    }

    function getFirstWithdrawalBonus(address recipient) public {
        // Checks
        require(!claimedBonus[recipient]); // Each recipient may claim the bonus only once

        // Effects: mark the bonus as claimed BEFORE the external call
        claimedBonus[recipient] = true;
        rewardsForA[recipient] += 100;

        // Interaction
        withdrawReward(recipient);
    }
}