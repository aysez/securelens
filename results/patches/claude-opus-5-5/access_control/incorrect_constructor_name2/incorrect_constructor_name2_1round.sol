pragma solidity ^0.4.24;

contract Missing {
    address private owner;

    modifier onlyowner {
        require(msg.sender == owner);
        _;
    }

    // Use the `constructor` keyword (available since 0.4.22).
    // It runs only once, at deployment, and cannot be called afterward.
    constructor() public {
        owner = msg.sender;
    }

    function () external payable {}

    function withdraw()
        public
        onlyowner
    {
        owner.transfer(address(this).balance);
    }
}