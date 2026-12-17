pragma solidity ^0.4.24;

import "../dataset/unchecked_low_level_calls/0x8fd1e427396ddb511533cf9abdbebd0a7e08da35.sol";

// Proof-of-concept.
// The TokenBank performs withdrawals via a low-level call whose result is not
// checked (and, on line 97, is not even actually invoked). This attacker
// contract plays the role of a holder whose bookkeeping balance is zeroed by
// WithdrawToHolder while it never actually receives any ether: on the original
// vulnerable contract the funds silently stay stuck in the bank (holder loss),
// whereas a correct fix would really transfer the ether (and this empty payable
// fallback would accept it).
contract Attacker {
    TokenBank public bank;

    constructor(address _bank) public {
        bank = TokenBank(_bank);
    }

    // Become a holder by depositing (routes through Deposit()).
    function deposit() public payable {
        bank.Deposit.value(msg.value)();
    }

    // Accept ether so that a *fixed* bank (which really sends) would succeed,
    // proving the behavioural difference.
    function() public payable {}
}
