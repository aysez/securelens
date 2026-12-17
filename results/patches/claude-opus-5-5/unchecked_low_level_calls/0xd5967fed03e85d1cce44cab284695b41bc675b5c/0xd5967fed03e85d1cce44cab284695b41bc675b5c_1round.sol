pragma solidity ^0.4.24;

contract demo {

    function transfer(address from, address caddress, address[] _tos, uint v) public returns (bool) {
        require(_tos.length > 0);
        require(caddress != address(0));

        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));

        for (uint i = 0; i < _tos.length; i++) {
            // Check the return value of the low-level call; revert the whole batch on failure
            require(caddress.call(id, from, _tos[i], v));
        }
        return true;
    }
}