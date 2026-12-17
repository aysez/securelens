pragma solidity ^0.4.25;

contract demo {
    function transfer(address from, address caddress, address[] _tos, uint[] v) public returns (bool) {
        require(_tos.length > 0);
        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));
        for (uint i = 0; i < _tos.length; i++) {
            require(caddress.call(id, from, _tos[i], v[i]));
            uint256 retSize;
            uint256 retVal;
            assembly {
                retSize := returndatasize()
                if eq(retSize, 32) {
                    returndatacopy(0, 0, 32)
                    retVal := mload(0)
                }
            }
            if (retSize == 32) {
                require(retVal != 0);
            }
        }
        return true;
    }
}