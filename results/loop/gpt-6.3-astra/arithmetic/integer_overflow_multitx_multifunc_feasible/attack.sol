pragma solidity ^0.4.23;

interface ICounter {
    function init() external;
    function run(uint256 input) external;
    function count() external view returns (uint256);
}
