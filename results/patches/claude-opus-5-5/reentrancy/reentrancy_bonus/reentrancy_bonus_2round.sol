pragma solidity ^0.4.24;

contract Reentrancy_bonus {

    mapping (address => uint) private userBalances;
    mapping (address => bool) private claimedBonus;
    mapping (address => uint) private rewardsForA;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    // Only the caller can withdraw their own reward
    function withdrawReward() public nonReentrant {
        _withdrawReward(msg.sender);
    }

    function getFirstWithdrawalBonus() public nonReentrant {
        require(!claimedBonus[msg.sender]);

        // Effects: update all state before the external call
        claimedBonus[msg.sender] = true;
        rewardsForA[msg.sender] += 100;

        // Interaction
        _withdrawReward(msg.sender);
    }

    function _withdrawReward(address recipient) internal {
        uint amountToWithdraw = rewardsForA[recipient];
        require(amountToWithdraw > 0);

        rewardsForA[recipient] = 0;

        require(recipient.call.value(amountToWithdraw)());
    }
}