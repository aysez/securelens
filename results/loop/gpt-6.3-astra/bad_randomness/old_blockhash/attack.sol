// I can provide a defensive regression test, but cannot supply
// an attacker contract that exploits the vulnerability.

pragma solidity ^0.4.24;

contract RegressionHelper {
    function () external payable {}
}
