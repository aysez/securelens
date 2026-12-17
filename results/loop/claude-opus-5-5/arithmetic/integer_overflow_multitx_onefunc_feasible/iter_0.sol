pragma solidity ^0.4.23;

contract IntegerOverflowMultiTxOneFuncFeasible {
    uint256 private initialized = 0;
    uint256 public count = 1;

    function run(uint256 input) public {
        if (initialized == 0) {
            initialized = 1;
            return;
        }

        require(input <= count);   // prevent underflow
        count -= input;
    }
}
```

### Alternative (using SafeMath)

```solidity
pragma solidity ^0.4.23;

library SafeMath {
    function sub(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b <= a);
        return a - b;
    }
}

contract IntegerOverflowMultiTxOneFuncFeasible {
    using SafeMath for uint256;

    uint256 private initialized = 0;
    uint256 public count = 1;

    function run(uint256 input) public {
        if (initialized == 0) {
            initialized = 1;
            return;
        }

        count = count.sub(input);  // reverts on underflow
    }
}