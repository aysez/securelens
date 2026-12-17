pragma solidity ^0.4.25;

contract DosNumber {

    uint numElements = 0;

    // Elements are kept in a mapping instead of a dynamic storage array.
    // `realLength` plays the role of the old `array.length` (number of
    // physically allocated slots). Resetting it is O(1), so no operation
    // ever has to iterate over / delete the whole data set.
    mapping(uint => uint) array;
    uint realLength = 0;

    function insertNnumbers(uint value, uint numbers) public {
        // Each iteration does constant, small work (no array resizing),
        // and the loop only consumes the caller's own transaction gas;
        // it cannot make shared state unusable for anyone else.
        for (uint i = 0; i < numbers; i++) {
            if (numElements == realLength) {
                realLength += 1;
            }
            array[numElements++] = value;
        }
    }

    function clear() public {
        require(numElements > 1500);
        numElements = 0;
    }

    // Previously `array = new uint[](0)` zeroed every storage slot, which
    // costs gas linear in the array size and eventually exceeds the block
    // gas limit, permanently blocking the reset. Now it is O(1): stale
    // mapping entries are unreachable (index >= realLength) and are simply
    // overwritten by later inserts.
    function clearDOS() public {
        require(numElements > 1500);
        realLength = 0;
        numElements = 0;
    }

    function getLengthArray() public view returns (uint) {
        return numElements;
    }

    function getRealLengthArray() public view returns (uint) {
        return realLength;
    }
}