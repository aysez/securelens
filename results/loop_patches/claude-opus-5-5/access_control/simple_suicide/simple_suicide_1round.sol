pragma solidity ^0.4.22;

contract SimpleSuicide {

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    function sudicideAnyone() public onlyOwner {
        selfdestruct(owner);
    }

}