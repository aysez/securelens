pragma solidity ^0.4.25;

interface ITimedCrowdsale {
    function isSaleFinished() external view returns (bool);
}

contract SaleChecker {
    function check(address sale) external view returns (bool) {
        return ITimedCrowdsale(sale).isSaleFinished();
    }
}
