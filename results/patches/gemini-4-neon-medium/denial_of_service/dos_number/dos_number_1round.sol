pragma solidity ^0.4.25;

contract DosNumber {

    uint public constant MAX_BATCH_SIZE = 100;

    uint numElements = 0;
    uint[] array;

    function insertNnumbers(uint value, uint numbers) public {
        require(numbers <= MAX_BATCH_SIZE, "Batch size exceeds limit");

        for (uint i = 0; i < numbers; i++) {
            if (numElements == array.length) {
                array.length += 1;
            }
            array[numElements++] = value;
        }
    }

    function clear() public {
        require(numElements > 1500, "Not enough elements to clear");
        numElements = 0;
    }

    function clearBatch(uint batchSize) public {
        require(batchSize <= MAX_BATCH_SIZE, "Batch size exceeds limit");

        uint toClear = batchSize;
        if (toClear > array.length) {
            toClear = array.length;
        }

        for (uint i = 0; i < toClear; i++) {
            array.length -= 1;
        }

        if (numElements > array.length) {
            numElements = array.length;
        }
    }

    function getLengthArray() public view returns (uint) {
        return numElements;
    }

    function getRealLengthArray() public view returns (uint) {
        return array.length;
    }
}