pragma solidity ^0.4.24;

contract Missing {
    address private owner;

    modifier onlyowner {
        require(msg.sender == owner);
        _;
    }

    // Real constructor: runs exactly once at deployment and cannot be
    // invoked afterwards, so ownership is fixed to the deployer.
    constructor()
        public
    {
        owner = msg.sender;
    }

    // Kept for interface compatibility. Previously anyone could call this
    // to become the owner (ACCESS_CONTROL vulnerability). It is now
    // restricted to the current owner, so it can no longer be used to
    // hijack ownership; for the legitimate owner it behaves as before.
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