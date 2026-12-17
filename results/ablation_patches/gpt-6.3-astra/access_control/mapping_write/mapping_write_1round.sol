pragma solidity ^0.4.24;

contract Map {
    address public owner;
    mapping(uint256 => uint256) private map;
    uint256 private length;

    constructor() public {
        owner = msg.sender;
    }

    function set(uint256 key, uint256 value) public {
        if (length <= key) {
            require(key < uint256(-1));
            length = key + 1;
        }
        map[key] = value;
    }

    function get(uint256 key) public view returns (uint256) {
        require(key < length);
        return map[key];
    }

    function withdraw() public {
        require(msg.sender == owner, "Only owner can withdraw");
        msg.sender.transfer(address(this).balance);
    }
}