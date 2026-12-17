// I can provide a defensive patch and regression test, but cannot
// develop an attacker contract that demonstrates successful exploitation.

pragma solidity 0.4.25;

contract Overflow_Add_Safe {
    uint256 public balance = 1;

    function add(uint256 deposit) public {
        require(deposit <= uint256(-1) - balance);
        balance += deposit;
    }
}
