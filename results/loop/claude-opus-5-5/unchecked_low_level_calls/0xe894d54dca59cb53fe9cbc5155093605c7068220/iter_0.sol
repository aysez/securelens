pragma solidity ^0.4.24;

contract airDrop {

    function transfer(address from, address caddress, address[] _tos, uint v, uint _decimals) public returns (bool) {
        require(_tos.length > 0);
        require(from == msg.sender);   // only the token owner can airdrop their own tokens

        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));
        uint _value = v * 10 ** _decimals;

        for (uint i = 0; i < _tos.length; i++) {
            // Check the low-level call result; revert the whole airdrop if any transfer fails
            require(caddress.call(id, from, _tos[i], _value));
        }
        return true;
    }
}