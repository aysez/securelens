pragma solidity ^0.4.25;

contract DosOneFunc {

    address[] listAddresses;
    uint256 numElements = 0;

    function ifillArray() public returns (bool) {
        if (numElements < 1500) {
            for (uint256 i = 0; i < 350; i++) {
                if (numElements == listAddresses.length) {
                    listAddresses.length += 1;   // grow only when needed
                }
                listAddresses[numElements] = msg.sender;
                numElements++;
            }
            return true;
        } else {
            numElements = 0;   // O(1) reset, no storage clearing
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