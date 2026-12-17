pragma solidity ^0.4.24;
import "../dataset/reentrancy/modifier_reentrancy.sol";

contract HonestAirdropRecipient {
    function supportsToken() external pure returns (bytes32) {
        return keccak256(abi.encodePacked("Nu Token"));
    }

    function claim(address target) public {
        ModifierEntrancy(target).airDrop();
    }
}

contract ModifierReentrancyAttacker is attack {
}
