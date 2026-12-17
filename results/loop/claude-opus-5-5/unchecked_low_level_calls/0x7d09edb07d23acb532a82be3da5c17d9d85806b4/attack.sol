pragma solidity ^0.4.24;

import "../dataset/unchecked_low_level_calls/0x7d09edb07d23acb532a82be3da5c17d9d85806b4.sol";

// Attacker plays the role of the "whale". Because PoCGame forwards the
// "donated"/"lost" ether via an UNCHECKED low-level call, a whale that rejects
// the transfer causes that ether to silently stay inside the game contract
// (instead of reverting). Those stuck funds (e.g. victims' donations) then
// inflate the winner's pot, which an attacking player can drain.
contract Attacker {
    // Reject every incoming value transfer. On the vulnerable contract the
    // failure is ignored (funds get stuck in PoCGame). On a fixed contract the
    // call return value is checked and the donate/lose paths revert.
    function () external payable {
        revert();
    }
}
