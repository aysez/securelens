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

    function _withdrawReward(address recipient) internal {
        uint amountToWithdraw = rewardsForA[recipient];
        rewardsForA[recipient] = 0;
        bool success = recipient.call.value(amountToWithdraw)();
        require(success);
    }

    function withdrawReward(address recipient) public nonReentrant {
        _withdrawReward(recipient);
    }

    function getFirstWithdrawalBonus(address recipient) public nonReentrant {
        require(!claimedBonus[recipient]); // Each recipient should only be able to claim the bonus once
        claimedBonus[recipient] = true;
        rewardsForA[recipient] += 100;
        _withdrawReward(recipient);
    }
}