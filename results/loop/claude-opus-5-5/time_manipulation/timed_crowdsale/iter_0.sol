pragma solidity ^0.4.25;

contract TimedCrowdsale {

    // Block number at which the sale ends.
    // Derived at deployment from the intended end date and average block time,
    // so it cannot be influenced by miners.
    uint256 public saleEndBlock;

    constructor(uint256 _saleEndBlock) public {
        require(_saleEndBlock > block.number, "End block must be in the future");
        saleEndBlock = _saleEndBlock;
    }

    function isSaleFinished() public view returns (bool) {
        return block.number >= saleEndBlock;
    }
}