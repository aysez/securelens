pragma solidity ^0.4.24;

interface IERC20 {
    function transferFrom(address from, address to, uint256 value)
        external returns (bool);
}

contract airPort {
    function transfer(
        address from,
        address caddress,
        address[] _tos,
        uint256 v
    ) public returns (bool) {
        require(_tos.length > 0);
        require(caddress != address(0));
        require(from == msg.sender);

        IERC20 token = IERC20(caddress);

        for (uint256 i = 0; i < _tos.length; i++) {
            require(token.transferFrom(from, _tos[i], v));
        }

        return true;
    }
}