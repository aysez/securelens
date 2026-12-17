pragma solidity ^0.4.15;`, `contract Overflow`, `uint private sellerBalance = 0;`, and `function add(uint value) public returns (bool)` preserves the original ABI and visibility (`public` was the implicit default in 0.4.15) without adding any unnecessary preconditions for honest callers.
- **Minor improvement:** Storing `sellerBalance + value` in a local variable (`newBalance`) avoids performing the addition twice and follows the standard SafeMath addition pattern.

### Fixed Contract

```solidity
pragma solidity ^0.4.15;

contract Overflow {
    uint private sellerBalance = 0;

    function add(uint value) public returns (bool) {
        uint newBalance = sellerBalance + value;
        require(newBalance >= sellerBalance);
        sellerBalance = newBalance;
        return true;
    }
}