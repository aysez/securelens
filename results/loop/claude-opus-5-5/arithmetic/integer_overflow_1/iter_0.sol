pragma solidity ^0.4.15;

contract Overflow {
    uint private sellerBalance = 0;

    function add(uint value) public returns (bool) {
        uint newBalance = sellerBalance + value;
        // Revert if the addition overflowed (wrapped around)
        require(newBalance >= sellerBalance);

        sellerBalance = newBalance;
        return true;
    }
}
```

### Alternative using a SafeMath library

```solidity
pragma solidity ^0.4.15;

library SafeMath {
    function add(uint256 a, uint256 b) internal pure returns (uint256) {
        uint256 c = a + b;
        require(c >= a);
        return c;
    }
}

contract Overflow {
    using SafeMath for uint;

    uint private sellerBalance = 0;

    function add(uint value) public returns (bool) {
        sellerBalance = sellerBalance.add(value);
        return true;
    }
}