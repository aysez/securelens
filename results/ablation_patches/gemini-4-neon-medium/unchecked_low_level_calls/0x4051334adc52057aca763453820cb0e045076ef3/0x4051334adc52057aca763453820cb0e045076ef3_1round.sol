pragma solidity ^0.4.24;

contract airdrop {

    function transfer(address from, address caddress, address[] _tos, uint v) public returns (bool) {
        require(_tos.length > 0);
        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));
        for (uint i = 0; i < _tos.length; i++) {
            bool success = caddress.call(id, from, _tos[i], v);
            require(success);

            uint256 returnSize;
            uint256 returnValue;
            assembly {
                returnSize := returndatasize()
                if iszero(lt(returnSize, 32)) {
                    returndatacopy(0x0, 0x0, 32)
                    returnValue := mload(0x0)
                }
            }
            require(returnSize == 0 || returnValue != 0);
        }
        return true;
    }
}