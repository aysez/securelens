pragma solidity ^0.4.22;

contract FibonacciBalance {

    // Keep the library address separate from the library's start slot.
    uint public start = 3;
    uint public calculatedFibNumber;
    address public fibonacciLibrary;
    uint public withdrawalCounter;

    constructor(address _fibonacciLibrary) public payable {
        fibonacciLibrary = _fibonacciLibrary;
    }

    function withdraw() public {
        withdrawalCounter += 1;

        // Calculate locally without delegatecall.
        calculatedFibNumber = fibonacci(withdrawalCounter);

        msg.sender.transfer(calculatedFibNumber * 1 ether);
    }

    function fibonacci(uint n) internal view returns (uint) {
        if (n == 0) return start;

        uint a = start;
        uint b = start + 1;

        for (uint i = 1; i < n; i++) {
            uint next = a + b;
            a = b;
            b = next;
        }

        return b;
    }

    // Prevent arbitrary delegated execution.
    function() public {
        revert();
    }
}

contract FibonacciLib {

    uint public start;
    uint public calculatedFibNumber;

    function setStart(uint _start) public {
        start = _start;
    }

    function setFibonacci(uint n) public {
        calculatedFibNumber = fibonacci(n);
    }

    function fibonacci(uint n) internal view returns (uint) {
        if (n == 0) return start;

        uint a = start;
        uint b = start + 1;

        for (uint i = 1; i < n; i++) {
            uint next = a + b;
            a = b;
            b = next;
        }

        return b;
    }
}