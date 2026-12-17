pragma solidity ^0.4.24;

import "../dataset/time_manipulation/timed_crowdsale.sol";

contract TimedCrowdsaleAttacker {
    TimedCrowdsale public target;
    bool public observedFinished;
    uint256 public observedTimestamp;
    bool public attacked;

    constructor(address _target) public {
        target = TimedCrowdsale(_target);
    }

    // Executed inside a block whose timestamp was chosen by the block producer.
    // It records whether the crowdsale reports itself finished, purely as a
    // consequence of the manipulated block.timestamp.
    function attack() public {
        observedTimestamp = block.timestamp;
        observedFinished = target.isSaleFinished();
        attacked = true;
    }
}
