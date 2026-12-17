pragma solidity ^0.4.22;

contract FibonacciBalance {

    address public fibonacciLibrary;
    // the current fibonacci number to withdraw
    uint public calculatedFibNumber;
    // the starting fibonacci sequence number
    uint public start = 3;
    uint public withdrawalCounter;
    // the fibonacci function selector (kept for reference/compatibility)
    bytes4 constant fibSig = bytes4(keccak256("setFibonacci(uint256)"));

    // constructor - loads the contract with ether
    constructor(address _fibonacciLibrary) public payable {
        fibonacciLibrary = _fibonacciLibrary;
    }

    function withdraw() public {
        withdrawalCounter += 1;
        // calculate the fibonacci number for the current withdrawal user
        // FIX: computed locally instead of delegatecall into an external
        // contract with a mismatched storage layout
        calculatedFibNumber = fibonacci(withdrawalCounter);
        msg.sender.transfer(calculatedFibNumber * 1 ether);
    }

    // same sequence as FibonacciLib.fibonacci, computed iteratively
    function fibonacci(uint n) internal view returns (uint) {
        uint a = start;
        uint b = start + 1;
        if (n == 0) return a;
        if (n == 1) return b;
        for (uint i = 2; i <= n; i++) {
            uint c = a + b;
            a = b;
            b = c;
        }
        return b;
    }

    // FIX: no longer forwards arbitrary calldata via delegatecall
    // (that allowed overwriting fibonacciLibrary / start and running
    // attacker code in this contract's context). Non-payable as before.
    function() public {
        revert();
    }
}

// library contract - calculates fibonacci-like numbers;
contract FibonacciLib {
    // initializing the standard fibonacci sequence;
    uint public start;
    uint public calculatedFibNumber;

    // modify the zeroth number in the sequence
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