pragma solidity ^0.4.0;

contract SimpleSuicide {

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    // Old-style constructor (valid for all 0.4.x compilers).
    // If compiling with >=0.4.22 only, this may be written as:
    //   constructor() public { owner = msg.sender; }
    function SimpleSuicide() public {
        owner = msg.sender;
    }

    // Only the deployer (owner) may destroy the contract; funds go to the owner.
    function sudicideAnyone() public onlyOwner {
        selfdestruct(owner);
    }

}