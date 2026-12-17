pragma solidity ^0.4.15;

contract Overflow {
    uint private sellerBalance = 0;

    function add(uint value) public returns (bool) {
        uint newBalance = sellerBalance + value;
        // Revert if the addition overflowed (wrapped around past 2^256 - 1)
        require(newBalance >= sellerBalance);

        sellerBalance = newBalance;
        return true;
    }
}