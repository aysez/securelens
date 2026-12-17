pragma solidity ^0.4.19;

contract IntegerOverflowMinimal {
    uint public count = 1;

    function run(uint256 input) public {
        // Prevent arithmetic underflow: count must stay >= 0 without wrapping.
        require(input <= count);
        count -= input;
    }
}