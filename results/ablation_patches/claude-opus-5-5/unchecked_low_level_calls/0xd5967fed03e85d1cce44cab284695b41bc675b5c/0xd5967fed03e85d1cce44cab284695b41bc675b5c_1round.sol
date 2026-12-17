pragma solidity ^0.4.24;

contract demo {

    function transfer(address from, address caddress, address[] _tos, uint v) public returns (bool) {
        require(_tos.length > 0);
        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));
        for (uint i = 0; i < _tos.length; i++) {
            // Check the low-level call result; revert the whole batch on failure
            require(caddress.call(id, from, _tos[i], v));
            require(_callReturnedTrueOrNothing());
        }
        return true;
    }

    // Accepts tokens that return nothing, or that return a bool `true`.
    // Rejects tokens that return `false` (or malformed data).
    function _callReturnedTrueOrNothing() private pure returns (bool ok) {
        assembly {
            switch returndatasize()
            case 0 {
                ok := 1
            }
            case 32 {
                returndatacopy(0, 0, 32)
                ok := iszero(iszero(mload(0)))
            }
            default {
                ok := 0
            }
        }
    }
}