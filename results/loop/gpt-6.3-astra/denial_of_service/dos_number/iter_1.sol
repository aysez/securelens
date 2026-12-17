pragma solidity ^0.4.25;

contract DosNumber {
    uint private numElements = 0;
    uint private arrayLength = 0;
    mapping(uint => uint) private array;

    uint public constant MAX_BATCH_SIZE = 100;

    function insertNnumbers(uint value, uint numbers) public {
        require(numbers <= MAX_BATCH_SIZE);
        require(numElements + numbers >= numElements);

        uint end = numElements + numbers;

        for (uint i = numElements; i < end; i++) {
            array[i] = value;
        }

        numElements = end;

        if (numElements > arrayLength) {
            arrayLength = numElements;
        }
    }

    function clear() public {
        require(numElements > 1500);
        numElements = 0;
    }

    function clearDOS() public {
        require(numElements > 1500);
        numElements = 0;
        arrayLength = 0;
    }

    function getLengthArray() public view returns (uint) {
        return numElements;
    }

    function getRealLengthArray() public view returns (uint) {
        return arrayLength;
    }
}