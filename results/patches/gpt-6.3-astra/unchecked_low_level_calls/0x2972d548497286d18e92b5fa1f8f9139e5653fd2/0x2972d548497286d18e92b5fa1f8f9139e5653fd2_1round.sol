pragma solidity ^0.4.25;

interface IERC20 {
    function transferFrom(
        address from,
        address to,
        uint256 value
    ) external returns (bool);
}

contract demo {
    function transfer(
        address from,
        address caddress,
        address[] _tos,
        uint256[] v
    ) public returns (bool) {
        require(from == msg.sender);
        require(caddress != address(0));
        require(_tos.length > 0);
        require(_tos.length == v.length);

        IERC20 token = IERC20(caddress);

        for (uint256 i = 0; i < _tos.length; i++) {
            require(token.transferFrom(from, _tos[i], v[i]));
        }

        return true;
    }
}