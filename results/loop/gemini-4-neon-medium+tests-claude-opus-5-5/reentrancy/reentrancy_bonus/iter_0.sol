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

    function _withdrawReward() internal {
        uint amountToWithdraw = rewardsForA[msg.sender];
        require(amountToWithdraw > 0);
        rewardsForA[msg.sender] = 0;
        msg.sender.transfer(amountToWithdraw);
    }

    function withdrawReward(address recipient) public nonReentrant {
        require(recipient == msg.sender);
        _withdrawReward();
    }

    function getFirstWithdrawalBonus(address recipient) public nonReentrant {
        require(recipient == msg.sender);
        require(!claimedBonus[msg.sender]);

        claimedBonus[msg.sender] = true;
        rewardsForA[msg.sender] += 100;

        _withdrawReward();
    }
}