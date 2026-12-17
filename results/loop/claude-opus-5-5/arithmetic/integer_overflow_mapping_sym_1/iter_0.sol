pragma solidity ^0.4.11;

contract IntegerOverflowMappingSym1 {
    mapping(uint256 => uint256) map;

    function init(uint256 k, uint256 v) public {
        require(v <= map[k]);   // prevent underflow
        map[k] -= v;
    }
}
```

**Alternative using a SafeMath-style helper:**

```solidity
pragma solidity ^0.4.11;

library SafeMath {
    function sub(uint256 a, uint256 b) internal pure returns (uint256) {
        assert(b <= a);
        return a - b;
    }
}

contract IntegerOverflowMappingSym1 {
    using SafeMath for uint256;
    mapping(uint256 => uint256) map;

    function init(uint256 k, uint256 v) public {
        map[k] = map[k].sub(v);
    }
}