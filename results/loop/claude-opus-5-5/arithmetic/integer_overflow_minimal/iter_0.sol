pragma solidity ^0.4.19;

contract IntegerOverflowMinimal {
    uint public count = 1;

    function run(uint256 input) public {
        require(input <= count);   // prevent underflow
        count -= input;
    }
}
```

**Alternative using a SafeMath-style subtraction:**

```solidity
pragma solidity ^0.4.19;

library SafeMath {
    function sub(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b <= a);
        return a - b;
    }
}

contract IntegerOverflowMinimal {
    using SafeMath for uint256;

    uint public count = 1;

    function run(uint256 input) public {
        count = count.sub(input);
    }
}