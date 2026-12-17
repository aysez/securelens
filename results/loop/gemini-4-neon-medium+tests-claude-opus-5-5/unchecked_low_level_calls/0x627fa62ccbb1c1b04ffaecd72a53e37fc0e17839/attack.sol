pragma solidity ^0.4.24;

import "../dataset/unchecked_low_level_calls/0x627fa62ccbb1c1b04ffaecd72a53e37fc0e17839.sol";

// Malicious "token" whose transfer() always reverts, so the low-level
// call in WithdrawToken returns false. Because TokenBank never checks that
// return value, a holder's recorded balance is wiped out even though the
// token transfer never actually happened.
contract MaliciousToken {
    bool public transferAttempted;

    function transfer(address, uint256) public returns (bool) {
        transferAttempted = true;
        // Force the low-level call to fail (returns false to the caller).
        revert();
    }
}
