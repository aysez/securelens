pragma solidity ^0.4.25;

contract DosOneFunc {
    uint256 public constant MAX_LENGTH = 1500;
    uint256 public constant MAX_BATCH_SIZE = 50;

    uint256 public currentRound;
    uint256 public listLength;
    mapping(uint256 => mapping(uint256 => address)) private listAddresses;

    function ifillArray(uint256 count) public returns (bool) {
        if (listLength < MAX_LENGTH) {
            require(count > 0 && count <= MAX_BATCH_SIZE, "Invalid batch size");

            uint256 remaining = MAX_LENGTH - listLength;
            uint256 iterations = count < remaining ? count : remaining;

            for (uint256 i = 0; i < iterations; i++) {
                listAddresses[currentRound][listLength] = msg.sender;
                listLength++;
            }
            return true;
        } else {
            // O(1) reset instead of clearing a large dynamic array
            currentRound++;
            listLength = 0;
            return false;
        }
    }

    function getAddress(uint256 index) public view returns (address) {
        require(index < listLength, "Index out of bounds");
        return listAddresses[currentRound][index];
    }
}