pragma solidity ^0.4.24;

contract Reentrancy_bonus {

    mapping(address => uint256) private userBalances;
    mapping(address => bool) private claimedBonus;
    mapping(address => uint256) private rewardsForA;

    bool private locked;

    modifier nonReentrant() {
        require(!locked, "Reentrant call");
        locked = true;
        _;
        locked = false;
    }

    function withdrawReward(address recipient) public nonReentrant {
        require(recipient == msg.sender, "Unauthorized recipient");
        _withdrawReward(recipient);
    }

    function getFirstWithdrawalBonus(address recipient) public nonReentrant {
        require(recipient == msg.sender, "Unauthorized recipient");
        require(!claimedBonus[recipient], "Bonus already claimed");

        // Update state before external interaction.
        claimedBonus[recipient] = true;
        rewardsForA[recipient] += 100;

        _withdrawReward(recipient);
    }

    function _withdrawReward(address recipient) private {
        uint256 amountToWithdraw = rewardsForA[recipient];
        require(amountToWithdraw > 0, "No rewards available");

        // Clear balance before transferring Ether.
        rewardsForA[recipient] = 0;

        require(
            recipient.call.value(amountToWithdraw)(""),
            "Ether transfer failed"
        );
    }
}