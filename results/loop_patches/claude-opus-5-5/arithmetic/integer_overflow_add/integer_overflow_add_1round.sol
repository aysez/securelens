pragma solidity ^0.4.19;

contract IntegerOverflowAdd {
    uint public count = 1;

    function run(uint256 input) public {
        uint256 newCount = count + input;
        // Reverts on unsigned overflow: a wrapped sum is always smaller than either operand.
        require(newCount >= count);
        count = newCount;
    }
}