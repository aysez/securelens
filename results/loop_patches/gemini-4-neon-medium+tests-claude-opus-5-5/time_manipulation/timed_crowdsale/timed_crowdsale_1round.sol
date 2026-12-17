pragma solidity ^0.4.25;

contract TimedCrowdsale {
  uint256 private constant SALE_DURATION_BLOCKS = 5760; // ~1 day at 15s/block
  uint256 private endBlock;

  constructor() public {
    endBlock = block.number + SALE_DURATION_BLOCKS;
  }

  // Sale finishes once the target block number is reached, avoiding block.timestamp manipulation
  function isSaleFinished() view public returns (bool) {
    return block.number >= endBlock;
  }
}