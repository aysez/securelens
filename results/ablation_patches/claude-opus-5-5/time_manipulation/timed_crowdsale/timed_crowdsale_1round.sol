pragma solidity ^0.4.25;

contract TimedCrowdsale {

    // Intended end of sale: January 1, 2019 00:00:00 UTC
    uint256 private constant SALE_END_TIMESTAMP = 1546300800;

    // Conservative average block time (seconds) used to convert the
    // remaining time into a block count at deployment.
    uint256 private constant AVG_BLOCK_TIME = 15;

    // Block number at which the sale ends. Fixed once at deployment,
    // so the end of the sale cannot be shifted by miners choosing
    // block timestamps when isSaleFinished() is called.
    uint256 private saleEndBlock;

    constructor() public {
        if (block.timestamp >= SALE_END_TIMESTAMP) {
            // Sale end date has already passed: sale is finished.
            saleEndBlock = block.number;
        } else {
            saleEndBlock = block.number +
                (SALE_END_TIMESTAMP - block.timestamp) / AVG_BLOCK_TIME;
        }
    }

    // Sale is finished once the precomputed end block has been reached.
    // No dependence on block.timestamp at call time.
    function isSaleFinished() public view returns (bool) {
        return block.number >= saleEndBlock;
    }
}