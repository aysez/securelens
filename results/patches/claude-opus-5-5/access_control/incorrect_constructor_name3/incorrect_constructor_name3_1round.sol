pragma solidity ^0.4.24;

contract Missing {
    address private owner;

    modifier onlyowner {
        require(msg.sender == owner);
        _;
    }

    // Proper constructor: runs only once, at deployment
    constructor() public {
        owner = msg.sender;
    }

    // Explicit visibility for the fallback function
    function () external payable {}

    function withdraw()
        public
        onlyowner
    {
        owner.transfer(address(this).balance);
    }
}