pragma solidity ^0.4.25;

contract DosOneFunc {
    uint256 private constant MAX_LENGTH = 1500;
    uint256 private constant BATCH_SIZE = 350;

    uint256 private currentRound;
    uint256 private listLength;
    mapping(uint256 => mapping(uint256 => address)) private listBatches;

    function ifillArray() public returns (bool) {
        if (listLength < MAX_LENGTH) {
            listBatches[currentRound][listLength / BATCH_SIZE] = msg.sender;
            listLength += BATCH_SIZE;
            return true;
        } else {
            currentRound += 1;
            listLength = 0;
            return false;
        }
    }
}