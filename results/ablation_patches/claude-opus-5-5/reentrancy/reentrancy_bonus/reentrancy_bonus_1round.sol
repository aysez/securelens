pragma solidity ^0.4.24;

contract Reentrancy_bonus {

    mapping (address => uint) private userBalances;
    mapping (address => bool) private claimedBonus;
    mapping (address => uint) private rewardsForA;

    bool private locked;

    // Only blocks nested (re-entrant) calls; normal top-level calls are unaffected
    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    // Allows the contract to hold ETH so rewards can actually be paid out
    function () public payable {}

    function withdrawReward(address recipient) public nonReentrant {
        _withdrawReward(recipient);
    }

    function getFirstWithdrawalBonus(address recipient) public nonReentrant {
        // Checks
        require(!claimedBonus[recipient]); // Each recipient should only be able to claim the bonus once

        // Effects: mark the bonus as claimed BEFORE any external interaction
        claimedBonus[recipient] = true;
        rewardsForA[recipient] += 100;

        // Interaction
        _withdrawReward(recipient);
    }

    function _withdrawReward(address recipient) private {
        uint amountToWithdraw = rewardsForA[recipient];
        // Effects before interaction
        rewardsForA[recipient] = 0;
        // Interaction last; revert (restoring state) on failure, as in the original
        require(recipient.call.value(amountToWithdraw)());
    }
}