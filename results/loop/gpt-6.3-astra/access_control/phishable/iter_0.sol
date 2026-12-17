pragma solidity ^0.4.22;

contract Phishable {
    address public owner;

    constructor(address _owner) public {
        require(_owner != address(0));
        owner = _owner;
    }

    function() public payable {}

    function withdrawAll() public {
        require(msg.sender == owner);
        owner.transfer(address(this).balance);
    }
}