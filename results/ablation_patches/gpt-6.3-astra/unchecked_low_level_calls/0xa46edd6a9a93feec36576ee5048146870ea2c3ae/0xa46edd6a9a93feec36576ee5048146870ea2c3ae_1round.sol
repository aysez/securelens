pragma solidity ^0.4.18;

contract ERC20 {
    function transferFrom(address from, address to, uint256 value)
        public returns (bool);
}

contract EBU {
    function transfer(
        address from,
        address caddress,
        address[] _tos,
        uint[] v
    ) public returns (bool) {
        require(_tos.length > 0);

        ERC20 token = ERC20(caddress);

        for (uint i = 0; i < _tos.length; i++) {
            require(token.transferFrom(from, _tos[i], v[i]));
        }

        return true;
    }
}