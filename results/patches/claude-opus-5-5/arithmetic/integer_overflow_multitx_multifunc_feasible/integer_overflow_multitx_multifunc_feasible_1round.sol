pragma solidity ^0.4.23;

contract IntegerOverflowMultiTxMultiFuncFeasible {
    uint256 private initialized = 0;
    uint256 public count = 1;

    function init() public {
        initialized = 1;
    }

    function run(uint256 input) public {
        if (initialized == 0) {
            return;
        }

        // Prevent integer underflow
        require(input <= count);
        count -= input;
    }
}
```

### Alternative (SafeMath)

```solidity
pragma solidity ^0.4.23;

library SafeMath {
    function sub(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b <= a);
        return a - b;
    }
}

contract IntegerOverflowMultiTxMultiFuncFeasible {
    using SafeMath for uint256;

    uint256 private initialized = 0;
    uint256 public count = 1;

    function init() public {
        initialized = 1;
    }

    function run(uint256 input) public {
        if (initialized == 0) {
            return;
        }

        count = count.sub(input);
    }
}