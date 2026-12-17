pragma solidity ^0.4.0;

contract SimpleSuicide {
    address private owner;

    function SimpleSuicide() public {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function sudicideAnyone() public onlyOwner {
        selfdestruct(owner);
    }
}