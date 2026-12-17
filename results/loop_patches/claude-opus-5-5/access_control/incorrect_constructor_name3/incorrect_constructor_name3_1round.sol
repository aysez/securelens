pragma solidity ^0.4.24;

contract Missing {
    address private owner;

    modifier onlyowner {
        require(msg.sender == owner);
        _;
    }

    // Real constructor: runs exactly once, at deployment.
    constructor() public {
        owner = msg.sender;
    }

    // Legacy function kept for interface compatibility.
    // It can no longer be used to take ownership: only the current owner
    // may call it, and it simply re-assigns the owner to itself.
    function Constructor()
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