pragma solidity ^0.4.25;

contract TimedCrowdsale {

  // Sale end expressed as a block height instead of a timestamp.
  // Block 6988615 is the Ethereum mainnet block mined at approximately
  // January 1, 2019 00:00 UTC (the originally intended end date).
  // Block numbers advance strictly by one per block and cannot be
  // chosen or skewed by the block producer, unlike block.timestamp.
  // Kept private so the contract's public interface is unchanged.
  uint256 private constant SALE_END_BLOCK = 6988615;

  // Sale should finish at (approximately) January 1, 2019
  function isSaleFinished() view public returns (bool) {
    return block.number >= SALE_END_BLOCK;
  }
}