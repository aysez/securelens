// I can provide a defensive regression test, but not an attacker
// contract designed to demonstrate successful exploitation.
pragma solidity ^0.4.15;

contract OverflowCaller {
    function deposit(address target, uint value) public {
        OverflowInterface(target).add(value);
    }
}

contract OverflowInterface {
    function add(uint value) public returns (bool);
}
