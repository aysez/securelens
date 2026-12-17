pragma solidity ^0.4.21;

contract TokenSaleClient {
    function buy(uint256 numTokens) public payable;
    function sell(uint256 numTokens) public;
    function balanceOf(address account) public view returns (uint256);
}
