pragma solidity ^0.4.25;

contract TimedCrowdsale {
    uint256 private constant SALE_DEADLINE = 1546300800;

    function isSaleFinished() public view returns (bool) {
        return block.timestamp >= SALE_DEADLINE;
    }
}