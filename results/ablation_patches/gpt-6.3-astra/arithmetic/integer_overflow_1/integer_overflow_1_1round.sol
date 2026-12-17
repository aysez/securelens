pragma solidity ^0.4.15;

contract Overflow {
    uint private sellerBalance = 0;

    function add(uint value) public returns (bool) {
        require(value <= uint256(-1) - sellerBalance);

        sellerBalance += value;
        return false;
    }
}