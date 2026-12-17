pragma solidity ^0.4.24;

contract airdrop {

    function transfer(address from, address caddress, address[] _tos, uint v) public returns (bool) {
        require(_tos.length > 0);
        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));
        for (uint i = 0; i < _tos.length; i++) {
            // Check both that the call did not revert AND that the token
            // reported success (handles tokens that return false on failure
            // as well as tokens that return nothing).
            require(_safeTransferFrom(caddress, id, from, _tos[i], v));
        }
        return true;
    }

    function _safeTransferFrom(
        address token,
        bytes4 selector,
        address from,
        address to,
        uint256 value
    ) internal returns (bool) {
        // A call to an address without code always "succeeds"; treat as failure.
        uint256 size;
        assembly { size := extcodesize(token) }
        if (size == 0) {
            return false;
        }

        bytes memory data = abi.encodeWithSelector(selector, from, to, value);
        bool result;

        assembly {
            let success := call(gas, token, 0, add(data, 0x20), mload(data), 0, 0)
            let rsize := returndatasize

            switch rsize
            case 0 {
                // Non-standard token that returns nothing: rely on revert semantics.
                result := success
            }
            default {
                switch lt(rsize, 0x20)
                case 1 {
                    // Malformed return data.
                    result := 0
                }
                default {
                    // Standard ERC-20: decode the returned bool.
                    let ptr := mload(0x40)
                    returndatacopy(ptr, 0, 0x20)
                    result := and(success, iszero(iszero(mload(ptr))))
                }
            }
        }

        return result;
    }
}