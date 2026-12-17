pragma solidity ^0.4.24;

contract Reentrancy_bonus {

    mapping(address => uint) private rewardsForA;
    mapping(address => bool) private claimedBonus;

    function withdrawReward(address recipient) public {
        require(recipient == msg.sender, "Unauthorized recipient");

        uint amountToWithdraw = rewardsForA[msg.sender];
        require(amountToWithdraw > 0, "No rewards available");

        // Update state before external interaction.
        rewardsForA[msg.sender] = 0;

        (bool success, ) = msg.sender.call.value(amountToWithdraw)("");
        require(success, "Withdrawal failed");
    }

    function getFirstWithdrawalBonus(address recipient) public {
        require(recipient == msg.sender, "Unauthorized recipient");
        require(!claimedBonus[msg.sender], "Bonus already claimed");

        // Update all state before transferring Ether.
        claimedBonus[msg.sender] = true;
        rewardsForA[msg.sender] += 100;

        withdrawReward(msg.sender);
    }
}