pragma solidity ^0.4.19;` (revert strings were introduced in `0.4.22`).

### Fixed Contract

```solidity
pragma solidity ^0.4.19;

contract IntegerOverflowMinimal {
    uint public count = 1;

    function run(uint256 input) public {
        require(count >= input);
        count -= input;
    }
}