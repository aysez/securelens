pragma solidity ^0.4.18;

contract EBU {

    function transfer(address from, address caddress, address[] _tos, uint[] v) public returns (bool) {
        require(_tos.length > 0);
        require(_tos.length == v.length);

        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));

        for (uint i = 0; i < _tos.length; i++) {
            require(caddress.call(id, from, _tos[i], v[i]));
        }
        return true;
    }
}
```

## Changes

1. **Checked the call result.** `require(caddress.call(...))` reverts the whole transaction if any transfer fails, so no partial or silent failures go unnoticed.
2. **Checked the array lengths.** `require(_tos.length == v.length)` stops `v[i]` from reading past the end of the array.

**Additional note:** The function is still `public` with no access control. Anyone can call it with any `from` address and spend any token allowance that was granted to this contract. In a real deployment, add an owner and restrict the function, for example:

```solidity
address public owner;
function EBU() public { owner = msg.sender; }
modifier onlyOwner() { require(msg.sender == owner); _; }