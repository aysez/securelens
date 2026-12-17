pragma solidity ^0.4.24;

contract Reentrancy_bonus {
    mapping(address => uint) private userBalances;
    mapping(address => bool) private claimedBonus;
    mapping(address => uint) private rewardsForA;

    function withdrawReward(address recipient) public {
        require(recipient == msg.sender, "Unauthorized recipient");

        uint amountToWithdraw = rewardsForA[recipient];
        require(amountToWithdraw > 0, "No rewards available");

        rewardsForA[recipient] = 0;

        (bool success, ) = msg.sender.call.value(amountToWithdraw)("");
        require(success, "Withdrawal failed");
    }

    function getFirstWithdrawalBonus(address recipient) public {
        require(recipient == msg.sender, "Unauthorized recipient");
        require(!claimedBonus[recipient], "Bonus already claimed");

        claimedBonus[recipient] = true;
        rewardsForA[recipient] += 100;

        withdrawReward(recipient);
    }
}