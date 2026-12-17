pragma solidity ^0.4.15;

contract Unprotected {
    address private owner;

    modifier onlyowner {
        require(msg.sender == owner);
        _;
    }

    function Unprotected()
        public
    {
        owner = msg.sender;
    }

    function changeOwner(address _newOwner)
        public
        onlyowner
    {
        require(_newOwner != address(0));
        owner = _newOwner;
    }
}
```

**Changes:**
1. **`onlyowner` is added to `changeOwner`.** This is the core fix: only the current owner can transfer ownership.
2. **`require(_newOwner != address(0))`** is a defensive check. It stops the owner from accidentally sending ownership to the zero address, which would lock the contract permanently.

The constructor-as-function-name syntax (`function Unprotected()`) is kept because the pragma targets `^0.4.15`. If you upgrade to `>=0.4.22`, use `constructor() public { ... }