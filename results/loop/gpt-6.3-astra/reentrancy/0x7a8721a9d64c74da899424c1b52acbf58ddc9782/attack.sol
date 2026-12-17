pragma solidity ^0.4.24;
import "../dataset/reentrancy/0x7a8721a9d64c74da899424c1b52acbf58ddc9782.sol";

// Defensive callback probe. Observes accounting during withdrawal
// without attempting a recursive withdrawal or extracting extra funds.
contract WithdrawalProbe {
    PrivateDeposit public target;
    uint256 public observedBalance;
    bool public callbackReceived;

    constructor(address _target) public {
        target = PrivateDeposit(_target);
    }

    function deposit() external payable {
        target.Deposit.value(msg.value)();
    }

    function withdraw(uint256 amount) external {
        target.CashOut(amount);
    }

    function() external payable {
        callbackReceived = true;
        observedBalance = target.balances(address(this));
    }
}
