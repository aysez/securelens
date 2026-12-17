pragma solidity ^0.4.25;

contract DosOneFunc {

    address[] listAddresses;
    uint256 numElements = 0;

    // Maximum number of entries written per call. Keeps the gas cost of a
    // single call small and constant (~20 SSTOREs worst case), so no call
    // can approach the block gas limit.
    uint256 constant BATCH_SIZE = 20;
    uint256 constant MAX_ELEMENTS = 1500;

    function ifillArray() public returns (bool) {
        if (numElements < MAX_ELEMENTS) {
            uint256 remaining = MAX_ELEMENTS - numElements;
            uint256 toAdd = remaining < BATCH_SIZE ? remaining : BATCH_SIZE;

            for (uint256 i = 0; i < toAdd; i++) {
                if (numElements == listAddresses.length) {
                    listAddresses.push(msg.sender);   // grow only when needed
                } else {
                    listAddresses[numElements] = msg.sender; // reuse slot
                }
                numElements++;
            }
            return true;
        } else {
            // O(1) logical reset; no loop over storage to clear it.
            numElements = 0;
            return false;
        }
    }

    function getLength() public view returns (uint256) {
        return numElements;
    }

    function getElement(uint256 index) public view returns (address) {
        require(index < numElements);
        return listAddresses[index];
    }
}