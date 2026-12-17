pragma solidity ^0.4.24;

contract Map {
    address public owner;
    // A mapping places each entry at keccak256(key . slot), so no key can be
    // chosen to reach slot 0 (owner). A dynamic array allowed that.
    mapping(uint256 => uint256) private map;

    constructor() public {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function set(uint256 key, uint256 value) public {
        map[key] = value;
    }

    function get(uint256 key) public view returns (uint256) {
        return map[key];
    }

    function withdraw() public onlyOwner {
        msg.sender.transfer(address(this).balance);
    }
}