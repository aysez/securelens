pragma solidity ^0.4.24;
import "../dataset/reentrancy/0x96edbe868531bd23a6c05e9d0c424ea64fb1b78b.sol";

// Defensive callback probe. It observes accounting during payment
// without attempting recursive withdrawals or extracting excess funds.
contract AccountingProbe {
    PENNY_BY_PENNY public target;
    uint public observedBalance;
    bool public callbackReceived;

    constructor(address _target) public {
        target = PENNY_BY_PENNY(_target);
    }

    function deposit() external payable {
        target.Put.value(msg.value)(0);
    }

    function withdraw(uint amount) external {
        target.Collect(amount);
    }

    function() external payable {
        require(msg.sender == address(target));
        callbackReceived = true;
        (, observedBalance) = target.Acc(address(this));
    }
}
