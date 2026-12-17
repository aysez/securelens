pragma solidity ^0.4.25;

contract DosNumber {

    address public owner;
    uint public constant MAX_INSERT_PER_TX = 100;   // bound loop iterations per call
    uint public constant MAX_ELEMENTS      = 10000; // hard cap on total stored items

    uint numElements = 0;
    uint[] array;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    function insertNnumbers(uint value, uint numbers) public onlyOwner {
        // Bound the loop so a single call can never exceed the block gas limit
        require(numbers > 0 && numbers <= MAX_INSERT_PER_TX);
        require(numElements + numbers > numElements);       // overflow check
        require(numElements + numbers <= MAX_ELEMENTS);

        for (uint i = 0; i < numbers; i++) {
            if (numElements == array.length) {
                array.push(value);
            } else {
                array[numElements] = value;
            }
            numElements++;
        }
    }

    // O(1) logical clear: storage slots are reused by later inserts,
    // so no gas-heavy deletion of the whole array is needed.
    function clear() public onlyOwner {
        require(numElements > 1500);
        numElements = 0;
    }

    // The gas-unbounded `clearDOS` (array = new uint[](0)) has been removed.
    // If physical deletion is really needed, do it in bounded batches:
    function shrinkArray(uint count) public onlyOwner {
        require(count > 0 && count <= MAX_INSERT_PER_TX);
        require(count <= array.length - numElements);  // only remove unused slots
        for (uint i = 0; i < count; i++) {
            delete array[array.length - 1];
            array.length--;
        }
    }

    function getLengthArray() public view returns (uint) {
        return numElements;
    }

    function getRealLengthArray() public view returns (uint) {
        return array.length;
    }
}