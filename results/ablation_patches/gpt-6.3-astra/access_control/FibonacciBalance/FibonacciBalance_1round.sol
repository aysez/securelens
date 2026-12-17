pragma solidity ^0.4.22;

contract FibonacciBalance {

    address public fibonacciLibrary;
    uint public calculatedFibNumber;
    uint public start = 3;
    uint public withdrawalCounter;

    constructor(address _fibonacciLibrary) public payable {
        fibonacciLibrary = _fibonacciLibrary;
    }

    function withdraw() public {
        withdrawalCounter += 1;

        calculatedFibNumber = fibonacci(withdrawalCounter);

        msg.sender.transfer(calculatedFibNumber * 1 ether);
    }

    function fibonacci(uint n) internal view returns (uint) {
        uint a = start;
        uint b = start + 1;

        if (n == 0) {
            return a;
        }

        for (uint i = 1; i < n; i++) {
            uint next = a + b;
            a = b;
            b = next;
        }

        return b;
    }

    // Forward calls without granting access to this contract's storage.
    function() public {
        require(fibonacciLibrary.call(msg.data));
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

    function fibonacci(uint n) internal returns (uint) {
        if (n == 0) return start;
        else if (n == 1) return start + 1;
        else return fibonacci(n - 1) + fibonacci(n - 2);
    }
}