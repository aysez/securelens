pragma solidity ^0.4.10;

contract TimeLockInterface {
    function deposit() public payable;
    function increaseLockTime(uint secondsToIncrease) public;
    function withdraw() public;
    function balances(address account) public view returns (uint);
    function lockTime(address account) public view returns (uint);
}
