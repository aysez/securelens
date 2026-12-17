pragma solidity ^0.4.25;

contract DosNumber {

    struct Run {
        uint start;
        uint count;
        uint value;
    }

    uint numElements = 0;
    uint realLength = 0;

    // Generation counter enables O(1) full resets in clearDOS() without unbounded storage deletion.
    uint generation = 0;
    mapping(uint => mapping(uint => Run)) runs;
    mapping(uint => uint) runCounts;

    function insertNnumbers(uint value, uint numbers) public {
        if (numbers == 0) {
            return;
        }

        uint newNumElements = numElements + numbers;
        require(newNumElements >= numElements);

        uint idx = runCounts[generation];
        runs[generation][idx] = Run({
            start: numElements,
            count: numbers,
            value: value
        });
        runCounts[generation] = idx + 1;

        numElements = newNumElements;
        if (numElements > realLength) {
            realLength = numElements;
        }
    }

    function clear() public {
        require(numElements > 1500);
        numElements = 0;
    }

    function clearDOS() public {
        require(numElements > 1500);
        generation += 1;
        numElements = 0;
        realLength = 0;
    }

    function getLengthArray() public view returns (uint) {
        return numElements;
    }

    function getRealLengthArray() public view returns (uint) {
        return realLength;
    }
}