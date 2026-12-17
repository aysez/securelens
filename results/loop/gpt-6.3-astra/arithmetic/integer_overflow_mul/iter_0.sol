pragma solidity ^0.4.19;

contract IntegerOverflowMul {
    uint256 public count = 2;

    function run(uint256 input) public {
        require(input == 0 || count <= uint256(-1) / input);
        count *= input;
    }
}