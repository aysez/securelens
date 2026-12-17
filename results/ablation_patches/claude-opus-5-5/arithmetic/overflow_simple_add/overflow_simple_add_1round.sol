pragma solidity 0.4.25;

contract Overflow_Add {
    uint256 public balance = 1;

    function add(uint256 deposit) public {
        uint256 newBalance = balance + deposit;
        require(newBalance >= balance, "Addition overflow");
        balance = newBalance;
    }
}