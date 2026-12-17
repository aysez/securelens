pragma solidity ^0.4.24;

contract airPort {

    function transfer(address from, address caddress, address[] _tos, uint v) public returns (bool) {
        require(_tos.length > 0);
        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));
        for (uint i = 0; i < _tos.length; i++) {
            // Verify the low-level call really succeeded; revert the whole batch otherwise
            require(_safeTransferFrom(caddress, id, from, _tos[i], v));
        }
        return true;
    }

    function _safeTransferFrom(address token, bytes4 id, address from, address to, uint v)
        internal
        returns (bool)
    {
        // A call to an address without code always "succeeds"; treat it as failure
        uint256 codeSize;
        assembly { codeSize := extcodesize(token) }
        if (codeSize == 0) {
            return false;
        }

        // Low-level call: its return value must be checked
        if (!token.call(id, from, to, v)) {
            return false;
        }

        // Handle both standard (returns bool) and non-standard (returns nothing) tokens
        uint256 retSize;
        assembly { retSize := returndatasize }

        if (retSize == 0) {
            // Non-standard token that reverts on failure and returns nothing
            return true;
        }
        if (retSize < 32) {
            // Malformed return data
            return false;
        }

        uint256 result;
        assembly {
            returndatacopy(0, 0, 32)
            result := mload(0)
        }
        // A token that returned false did not transfer
        return result != 0;
    }
}