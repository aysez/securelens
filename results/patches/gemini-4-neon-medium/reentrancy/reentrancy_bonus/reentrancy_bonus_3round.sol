pragma solidity ^0.4.24;

contract Reentrancy_bonus {
    mapping (address => uint) private userBalances;
    mapping (address => bool) private claimedBonus;
    mapping (address => uint) private rewardsForA;

    bool private locked;

    modifier nonReentrant() {
        require(!locked, "Reentrant call");
        locked = true;
        _;
        locked = false;
    }

    function _withdrawReward() internal {
        uint amountToWithdraw = rewardsForA[msg.sender];
        require(amountToWithdraw > 0, "No reward to withdraw");
        rewardsForA[msg.sender] = 0;
        msg.sender.transfer(amountToWithdraw);
    }

    function withdrawReward() public nonReentrant {
        _withdrawReward();
    }

    function getFirstWithdrawalBonus() public nonReentrant {
        require(!claimedBonus[msg.sender], "Bonus already claimed");

        claimedBonus[msg.sender] = true;
        rewardsForA[msg.sender] += 100;

        _withdrawReward();
    }
}