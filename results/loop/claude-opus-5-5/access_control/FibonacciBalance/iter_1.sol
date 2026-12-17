pragma solidity ^0.4.22;

contract FibonacciBalance {

    // NOTE: storage layout MUST match FibonacciLib (slot0 = start,
    // slot1 = calculatedFibNumber) so delegatecalls cannot clobber
    // other state such as the library pointer.

    // the starting fibonacci sequence number
    uint public start = 3;
    // the current fibonacci number to withdraw
    uint public calculatedFibNumber;
    // library address (placed after the library's storage variables)
    address public fibonacciLibrary;
    uint public withdrawalCounter;
    // the fibonacci function selector
    bytes4 constant fibSig = bytes4(keccak256("setFibonacci(uint256)"));

    // constructor - loads the contract with ether
    constructor(address _fibonacciLibrary) public payable {
        fibonacciLibrary = _fibonacciLibrary;
    }

    function withdraw() public {
        withdrawalCounter += 1;
        address lib = fibonacciLibrary;
        // calculate the fibonacci number for the current withdrawal user
        // this sets calculatedFibNumber
        require(lib.delegatecall(fibSig, withdrawalCounter));
        require(fibonacciLibrary == lib);
        msg.sender.transfer(calculatedFibNumber * 1 ether);
    }

    // allow users to call the fibonacci calculation library function only
    function() public {
        require(msg.sig == fibSig);
        address lib = fibonacciLibrary;
        require(lib.delegatecall(msg.data));
        require(fibonacciLibrary == lib);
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