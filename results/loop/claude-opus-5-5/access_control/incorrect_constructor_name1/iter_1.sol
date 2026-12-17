pragma solidity ^0.4.24;

contract Missing {
    address private owner;

    modifier onlyowner {
        require(msg.sender == owner);
        _;
    }

    // Proper constructor: runs exactly once, at deployment,
    // and sets the deployer as the owner.
    constructor()
        public
    {
        owner = msg.sender;
    }

    // Kept for interface compatibility. Previously anyone could call this
    // to take ownership. Now only the current owner can call it, and the
    // call has no effect, so it can no longer be used to hijack the contract.
    function IamMissing()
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