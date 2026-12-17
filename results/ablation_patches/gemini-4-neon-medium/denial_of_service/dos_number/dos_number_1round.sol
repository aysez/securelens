pragma solidity ^0.4.25;

contract DosNumber {

    struct Run {
        uint startIndex;
        uint count;
        uint value;
    }

    uint numElements = 0;
    uint realLength = 0;
    uint generation = 0;
    mapping(uint => Run[]) runs;

    function insertNnumbers(uint value, uint numbers) public {
        if (numbers > 0) {
            uint newNumElements = numElements + numbers;
            require(newNumElements >= numElements);
            runs[generation].push(Run(numElements, numbers, value));
            numElements = newNumElements;
            if (numElements > realLength) {
                realLength = numElements;
            }
        }
    }

    function clear() public {
        require(numElements > 1500);
        numElements = 0;
    }

    function clearDOS() public {
        require(numElements > 1500);
        generation += 1;
        realLength = 0;
        numElements = 0;
    }

    function getLengthArray() public view returns(uint) {
        return numElements;
    }

    function getRealLengthArray() public view returns(uint) {
        return realLength;
    }
}