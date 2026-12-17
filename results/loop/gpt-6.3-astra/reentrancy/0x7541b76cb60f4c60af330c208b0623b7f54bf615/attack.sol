pragma solidity ^0.4.24;
import "../dataset/reentrancy/0x7541b76cb60f4c60af330c208b0623b7f54bf615.sol";

// Defensive callback probe. I can provide a regression test for stale
// accounting, but cannot provide an attacker that drains other users' funds.
contract AccountingProbe {
    U_BANK public bank;
    uint public observedBalance;
    bool public callbackReceived;

    constructor(address target) public {
        bank = U_BANK(target);
    }

    function deposit() external payable {
        bank.Put.value(msg.value)(0);
    }

    function withdraw(uint amount) external {
        bank.Collect(amount);
    }

    function() external payable {
        require(msg.sender == address(bank));
        callbackReceived = true;
        (, observedBalance) = bank.Acc(address(this));
    }
}
