pragma solidity ^0.4.25;

contract demo {
    address public owner;

    constructor() public {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function transfer(address from, address caddress, address[] _tos, uint[] v)
        public
        onlyOwner
        returns (bool)
    {
        require(_tos.length > 0);
        require(_tos.length == v.length);
        require(caddress != address(0));

        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));

        for (uint i = 0; i < _tos.length; i++) {
            // Check the low-level call result; revert the whole batch on failure
            require(caddress.call(id, from, _tos[i], v[i]));
        }
        return true;
    }
}