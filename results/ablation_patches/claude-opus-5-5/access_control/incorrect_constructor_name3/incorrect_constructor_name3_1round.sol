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

    // Kept for public-interface compatibility with the original contract.
    // It can no longer take ownership: owner is always set by the real
    // constructor at deployment, so this assignment never runs afterwards.
    function Constructor()
        public
    {
        if (owner == address(0)) {
            owner = msg.sender;
        }
    }

    function () external payable {}

    function withdraw()
        public
        onlyowner
    {
        owner.transfer(address(this).balance);
    }
}