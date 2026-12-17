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

    // Allow the contract to be funded so bonuses can be paid out
    function() public payable {}

    // Only the caller can withdraw their own rewards
    function withdrawReward() public nonReentrant {
        _withdrawReward(msg.sender);
    }

    function getFirstWithdrawalBonus() public nonReentrant {
        // Checks
        require(!claimedBonus[msg.sender]);

        // Effects (all state updates BEFORE the external call)
        claimedBonus[msg.sender] = true;
        rewardsForA[msg.sender] += 100;

        // Interaction
        _withdrawReward(msg.sender);
    }

    function _withdrawReward(address recipient) internal {
        uint amountToWithdraw = rewardsForA[recipient];
        require(amountToWithdraw > 0);

        // Effects
        rewardsForA[recipient] = 0;

        // Interaction
        require(recipient.call.value(amountToWithdraw)());
    }
}