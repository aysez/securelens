pragma solidity ^0.4.19;

contract IntegerOverflowAdd {
    uint256 public count = 1;

    function run(uint256 input) public {
        require(input <= uint256(-1) - count);
        count += input;
    }
}