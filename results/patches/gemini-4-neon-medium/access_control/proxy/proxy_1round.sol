pragma solidity ^0.4.24;

contract Proxy {

    address owner;

    modifier onlyOwner {
        require(msg.sender == owner);
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    function forward(address callee, bytes _data) public onlyOwner {
        require(callee.delegatecall(_data));
    }

}