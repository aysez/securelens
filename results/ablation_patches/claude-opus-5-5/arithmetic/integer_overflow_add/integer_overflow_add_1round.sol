pragma solidity ^0.4.19;

contract IntegerOverflowAdd {
    uint public count = 1;

    function run(uint256 input) public {
        uint256 newCount = count + input;
        // Reverts only on overflow (wrap-around); all non-overflowing inputs behave as before.
        require(newCount >= count);
        count = newCount;
    }
}