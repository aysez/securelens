pragma solidity ^0.4.24;

contract airPort {
    function transfer(address from, address caddress, address[] _tos, uint v) public returns (bool) {
        require(_tos.length > 0);
        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));
        for (uint i = 0; i < _tos.length; i++) {
            require(caddress.call(id, from, _tos[i], v));
            bool retVal = true;
            assembly {
                switch returndatasize()
                case 0 {
                    retVal := 1
                }
                case 32 {
                    returndatacopy(0, 0, 32)
                    retVal := iszero(iszero(mload(0)))
                }
                default {
                    retVal := 0
                }
            }
            require(retVal);
        }
        return true;
    }
}