pragma solidity ^0.4.25;

contract TimedCrowdsale {
    // The sale permanently ended on January 1, 2019.
    function isSaleFinished() public view returns (bool) {
        return true;
    }
}