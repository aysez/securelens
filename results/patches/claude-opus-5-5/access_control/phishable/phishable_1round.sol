pragma solidity ^0.4.22;

contract Phishable {
    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner, "Caller is not the owner");
        _;
    }

    constructor(address _owner) public {
        require(_owner != address(0), "Invalid owner");
        owner = _owner;
    }

    function () public payable {}

    function withdrawAll() public onlyOwner {
        owner.transfer(address(this).balance);
    }
}