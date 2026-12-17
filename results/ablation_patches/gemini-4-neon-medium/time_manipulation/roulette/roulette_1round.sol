pragma solidity ^0.4.25;

contract Roulette {
    uint public pastBlockTime; // Forces one bet per block
    uint256 private nonce;

    constructor() public payable {} // initially fund contract

    // fallback function used to make a bet
    function () public payable {
        require(msg.value == 10 ether); // must send 10 ether to play
        require(block.number != pastBlockTime); // only 1 transaction per block
        pastBlockTime = block.number;
        nonce++;

        bytes32 prevHash = block.number > 0 ? blockhash(block.number - 1) : bytes32(0);
        uint256 randomValue = uint256(
            keccak256(abi.encodePacked(prevHash, msg.sender, block.number, nonce))
        );

        if (randomValue % 15 == 0) { // winner
            msg.sender.transfer(address(this).balance);
        }
    }
}