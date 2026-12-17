pragma solidity ^0.4.24;

contract Reentrancy_bonus {

    mapping (address => uint) private userBalances;
    mapping (address => bool) private claimedBonus;
    mapping (address => uint) private rewardsForA;

    function withdrawReward(address recipient) public {
        require(recipient == msg.sender);

        uint amountToWithdraw = rewardsForA[msg.sender];
        rewardsForA[msg.sender] = 0;

        (bool success, ) = msg.sender.call.value(amountToWithdraw)("");
        require(success);
    }

    function getFirstWithdrawalBonus(address recipient) public {
        require(recipient == msg.sender);
        require(!claimedBonus[msg.sender]);

        claimedBonus[msg.sender] = true;
        rewardsForA[msg.sender] += 100;

        withdrawReward(msg.sender);
    }
}