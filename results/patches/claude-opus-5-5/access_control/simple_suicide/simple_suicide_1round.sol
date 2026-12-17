pragma solidity ^0.4.0;

contract SimpleSuicide {

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function SimpleSuicide() public {
        owner = msg.sender;
    }

    function sudicideAnyone() public onlyOwner {
        selfdestruct(owner);
    }

}
```

**What changed:**
1. **`owner` state variable**: stores the privileged address.
2. **Constructor**: sets `owner` to the deployer. It uses the old-style constructor, which matches `^0.4.0`. On `^0.4.22` or later, use `constructor() public { ... }