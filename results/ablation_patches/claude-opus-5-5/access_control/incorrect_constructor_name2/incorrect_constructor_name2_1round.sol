pragma solidity ^0.4.24;

contract Missing {
    address private owner;

    modifier onlyowner {
        require(msg.sender == owner);
        _;
    }

    // Proper constructor (runs exactly once, at deployment).
    constructor() public {
        owner = msg.sender;
    }

    // Kept for interface compatibility. Previously anyone could call this
    // to take ownership. It is now restricted to the current owner, so it
    // can no longer be used to hijack the contract.
    function missing()
        public
        onlyowner
    {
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