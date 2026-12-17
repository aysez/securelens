pragma solidity ^0.4.24;

import "../dataset/unchecked_low_level_calls/0x3a0e9acd953ffc0dd18d63603488846a6b8b2b01.sol";

// Proof-of-concept "token" used to trigger the unchecked low-level call.
// Its transfer() always reverts, i.e. it simulates a token whose transfer
// fails. The vulnerable bank ignores the return value of token.call(...),
// so the failing transfer goes unnoticed and the holder's recorded balance
// is wiped even though no tokens (funds) were ever delivered.
contract MaliciousToken {
    event TransferAttempted(address to, uint256 amount);

    // Matches selector bytes4(sha3("transfer(address,uint256)")) = 0xa9059cbb
    function transfer(address to, uint256 amount) public returns (bool) {
        emit TransferAttempted(to, amount);
        // Always fail. A checked call (require(token.call(...))) would revert
        // the whole WitdrawTokenToHolder call; the vulnerable version ignores it.
        revert("transfer failed");
    }

    function () public payable {}
}
