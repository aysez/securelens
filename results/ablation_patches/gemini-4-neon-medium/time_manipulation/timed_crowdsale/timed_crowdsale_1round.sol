pragma solidity ^0.4.25;

contract TimedCrowdsale {
  // Ethereum mainnet block number corresponding to January 1, 2019 00:00:00 UTC
  uint256 private constant END_BLOCK = 6988614;

  // Sale finishes at the target block number instead of relying on block.timestamp
  function isSaleFinished() view public returns (bool) {
    return block.number >= END_BLOCK;
  }
}