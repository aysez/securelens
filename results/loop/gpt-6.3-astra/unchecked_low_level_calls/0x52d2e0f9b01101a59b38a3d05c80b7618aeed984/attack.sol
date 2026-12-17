pragma solidity ^0.4.19;

// Benign receiver for functional regression testing.
// I can provide functional tests, but not an attacker contract.
contract TestReceiver {
    uint256 public callCount;

    function() external payable {
        callCount++;
    }
}
