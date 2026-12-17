pragma solidity ^0.4.11`.

Here is the full fixed contract:

```solidity
pragma solidity ^0.4.11;

contract IntegerOverflowMappingSym1 {
    mapping(uint256 => uint256) map;

    function init(uint256 k, uint256 v) public {
        require(map[k] >= v);
        map[k] -= v;
    }
}