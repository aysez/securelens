pragma solidity ^0.4.19;

contract CryptoRouletteInterface {
    function play(uint256 number) public payable;
    function betPrice() public view returns (uint256);
    function gamesPlayed(uint256 index)
        public view returns (address, uint256);
}
