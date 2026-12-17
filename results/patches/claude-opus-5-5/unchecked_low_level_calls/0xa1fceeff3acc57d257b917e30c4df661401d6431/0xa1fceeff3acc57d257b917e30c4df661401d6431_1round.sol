pragma solidity ^0.4.18;

contract AirDropContract {

    function AirDropContract() public {
    }

    modifier validAddress(address addr) {
        require(addr != address(0x0));
        require(addr != address(this));
        _;
    }

    function transfer(address contract_address, address[] tos, uint[] vs)
        public
        validAddress(contract_address)
        returns (bool)
    {
        require(tos.length > 0);
        require(vs.length > 0);
        require(tos.length == vs.length);

        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));

        for (uint i = 0; i < tos.length; i++) {
            require(tos[i] != address(0x0));
            // Check the result of the low-level call; revert the whole batch on failure
            require(contract_address.call(id, msg.sender, tos[i], vs[i]));
        }
        return true;
    }
}
```

## What Changed

1. **Checked return value:** `contract_address.call(...)` is now wrapped in `require(...)`. Any failed transfer reverts the whole transaction, so the batch is atomic and `true` is only returned when every call succeeded.
2. **Recipient validation (extra hardening):** zero-address recipients are rejected so tokens aren't accidentally burned.

## Limitation

In Solidity 0.4.x, `call` only reports whether the call reverted. It does not decode the token's `bool` return value. Some non-standard tokens return `false` instead of reverting. For full safety, use a typed interface:

```solidity
interface ERC20 {
    function transferFrom(address from, address to, uint256 value) external returns (bool);
}