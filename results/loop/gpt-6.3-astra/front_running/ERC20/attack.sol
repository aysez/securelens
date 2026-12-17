pragma solidity ^0.4.24;

contract TokenInterface {
    function allowance(address owner, address spender)
        public view returns (uint256);
}

contract AllowanceObserver {
    function readAllowance(
        address token,
        address owner,
        address spender
    ) public view returns (uint256) {
        return TokenInterface(token).allowance(owner, spender);
    }
}
