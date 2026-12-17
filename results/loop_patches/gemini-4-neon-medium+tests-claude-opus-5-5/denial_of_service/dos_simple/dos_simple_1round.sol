pragma solidity ^0.4.25;

contract DosOneFunc {
    uint256 constant MAX_LENGTH = 1500;
    uint256 constant BATCH_SIZE = 10;

    uint256 currentRound;
    uint256 listLength;
    mapping(uint256 => mapping(uint256 => address)) listAddresses;

    function ifillArray() public returns (bool) {
        if (listLength < MAX_LENGTH) {
            uint256 remaining = MAX_LENGTH - listLength;
            uint256 iterations = BATCH_SIZE < remaining ? BATCH_SIZE : remaining;
            uint256 len = listLength;
            uint256 round = currentRound;

            for (uint256 i = 0; i < iterations; i++) {
                listAddresses[round][len + i] = msg.sender;
            }
            listLength = len + iterations;
            return true;
        } else {
            currentRound++;
            listLength = 0;
            return false;
        }
    }
}