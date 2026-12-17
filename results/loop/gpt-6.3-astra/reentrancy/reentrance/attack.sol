pragma solidity ^0.4.18;

contract ReentranceInterface {
    function donate(address _to) public payable;
    function withdraw(uint _amount) public;
    function balanceOf(address _who) public view returns (uint);
}

// Defensive callback observer. Does not initiate recursive withdrawals.
contract Attacker {
    ReentranceInterface public target;
    uint public balanceDuringCallback;
    bool public callbackReceived;

    function Attacker(address _target) public {
        target = ReentranceInterface(_target);
    }

    function deposit() public payable {
        target.donate.value(msg.value)(address(this));
    }

    function withdraw(uint _amount) public {
        target.withdraw(_amount);
    }

    function() public payable {
        callbackReceived = true;
        balanceDuringCallback = target.balanceOf(address(this));
    }
}
