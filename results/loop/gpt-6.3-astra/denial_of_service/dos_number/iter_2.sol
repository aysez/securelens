pragma solidity ^0.4.25;

contract DosNumber {
    uint private numElements = 0;
    uint private arrayLength = 0;

    struct Range {
        uint value;
        uint end;
    }

    mapping(uint => Range) private ranges;
    uint private rangeCount = 0;

    uint public constant MAX_BATCH_SIZE = 100;

    function insertNnumbers(uint value, uint numbers) public {
        if (numbers == 0) {
            return;
        }

        uint end = numElements + numbers;
        require(end >= numElements);

        ranges[rangeCount] = Range(value, end);
        rangeCount++;

        numElements = end;

        if (numElements > arrayLength) {
            arrayLength = numElements;
        }
    }

    function clear() public {
        require(numElements > 1500);

        numElements = 0;
        rangeCount = 0;
    }

    function clearDOS() public {
        require(numElements > 1500);

        numElements = 0;
        arrayLength = 0;
        rangeCount = 0;
    }

    function getLengthArray() public view returns (uint) {
        return numElements;
    }

    function getRealLengthArray() public view returns (uint) {
        return arrayLength;
    }
}