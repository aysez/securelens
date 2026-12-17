pragma solidity ^0.4.25;

contract DosOneFunc {

    address[] listAddresses;
    uint256 numElements = 0;

    function ifillArray() public returns (bool) {
        if (numElements < 1500) {
            // Fixed, bounded amount of work per call (350 writes).
            for (uint256 i = 0; i < 350; i++) {
                if (numElements == listAddresses.length) {
                    // Grow the physical array only when no reusable slot exists.
                    listAddresses.length += 1;
                }
                listAddresses[numElements] = msg.sender;
                numElements++;
            }
            return true;
        } else {
            // O(1) logical reset: no unbounded storage clearing,
            // so this branch can never exceed the block gas limit.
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