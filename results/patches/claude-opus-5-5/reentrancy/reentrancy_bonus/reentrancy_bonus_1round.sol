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

    // Allow the contract to be funded so rewards can be paid out
    function () public payable {}

    // Only the caller can withdraw their own rewards
    function withdrawReward() public nonReentrant {
        _withdrawReward(msg.sender);
    }

    function getFirstWithdrawalBonus() public nonReentrant {
        // Checks
        require(!claimedBonus[msg.sender]);

        // Effects: update all state BEFORE any external call
        claimedBonus[msg.sender] = true;
        rewardsForA[msg.sender] += 100;

        // Interactions
        _withdrawReward(msg.sender);
    }

    function _withdrawReward(address recipient) private {
        uint amountToWithdraw = rewardsForA[recipient];
        require(amountToWithdraw > 0);

        // Effects before interaction
        rewardsForA[recipient] = 0;

        // Interaction last
        require(recipient.call.value(amountToWithdraw)());
    }
}