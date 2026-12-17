pragma solidity ^0.4.24;

interface IERC20 {
    function transferFrom(address from, address to, uint256 value)
        external returns (bool);
}

contract airDrop {

    function transfer(
        address from,
        address caddress,
        address[] _tos,
        uint256 v,
        uint256 _decimals
    ) public returns (bool) {
        require(_tos.length > 0);
        require(from == msg.sender);
        require(caddress != address(0));
        require(_decimals <= 77);

        uint256 multiplier = 10 ** _decimals;
        uint256 _value = v * multiplier;
        require(_value / multiplier == v);

        IERC20 token = IERC20(caddress);

        for (uint256 i = 0; i < _tos.length; i++) {
            require(_tos[i] != address(0));
            require(
                token.transferFrom(from, _tos[i], _value),
                "Token transfer failed"
            );
        }

        return true;
    }
}