pragma solidity ^0.4.25;

contract DosNumber {

    // Upper bound on loop iterations in a single call (keeps every call far
    // below the block gas limit, independent of the caller-supplied `numbers`).
    uint constant MAX_INSERT_PER_TX = 100;
    // Hard cap on total stored items, so storage can't grow without limit.
    uint constant MAX_ELEMENTS = 10000;
    // Gas kept in reserve so the function can always finish cleanly
    // (final SSTORE of numElements + return) instead of running out of gas.
    uint constant GAS_RESERVE = 40000;

    uint numElements = 0;
    uint[] array;

    // Bounded insertion: at most MAX_INSERT_PER_TX elements are written per
    // call, and the loop also stops early if gas runs low. A huge `numbers`
    // value can no longer make the transaction run out of gas; the caller
    // can call again to insert more.
    function insertNnumbers(uint value, uint numbers) public {
        uint n = numElements;
        uint len = array.length;

        uint toInsert = numbers;
        if (toInsert > MAX_INSERT_PER_TX) {
            toInsert = MAX_INSERT_PER_TX;
        }
        if (n >= MAX_ELEMENTS) {
            return;
        }
        if (toInsert > MAX_ELEMENTS - n) {
            toInsert = MAX_ELEMENTS - n;
        }

        for (uint i = 0; i < toInsert; i++) {
            if (gasleft() < GAS_RESERVE) {
                break;
            }
            if (n == len) {
                array.push(value);
                len++;
            } else {
                array[n] = value;
            }
            n++;
        }

        numElements = n;
    }

    function clear() public {
        require(numElements > 1500);
        numElements = 0;
    }

    // Previously did `array = new uint[](0)`, which deletes every storage slot
    // and has unbounded gas cost. Now an O(1) logical clear: later inserts
    // reuse the old slots, so deleting them isn't needed.
    function clearDOS() public {
        require(numElements > 1500);
        numElements = 0;
    }

    function getLengthArray() public view returns (uint) {
        return numElements;
    }

    function getRealLengthArray() public view returns (uint) {
        return array.length;
    }
}