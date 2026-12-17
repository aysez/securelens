pragma solidity ^0.4.24;

contract Missing {
    address private owner;

    modifier onlyowner {
        require(msg.sender == owner);
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    function Constructor()
        public
        onlyowner
    {
        owner = msg.sender;
    }

    function () public payable {}

    function withdraw()
        public
        onlyowner
    {
        owner.transfer(address(this).balance);
    }
}