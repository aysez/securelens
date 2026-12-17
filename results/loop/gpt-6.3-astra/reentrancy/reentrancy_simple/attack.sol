pragma solidity ^0.4.24;
import "../dataset/reentrancy/reentrancy_simple.sol";

contract ReentrancyProbe {
    Reentrance public target;
    uint256 public balanceDuringCallback;
    bool public callbackObserved;

    constructor(address _target) public {
        target = Reentrance(_target);
    }

    function deposit() external payable {
        target.addToBalance.value(msg.value)();
    }

    function withdraw() external {
        target.withdrawBalance();
    }

    function() external payable {
        callbackObserved = true;
        balanceDuringCallback = target.getBalance(address(this));
    }
}
