pragma solidity ^0.4.22;

library FibonacciLib {
    function fibonacci(uint start, uint n) internal pure returns (uint) {
        if (n == 0) return start;
        else if (n == 1) return start + 1;
        else return fibonacci(start, n - 1) + fibonacci(start, n - 2);
    }
}

contract FibonacciBalance {
    address public owner;
    uint public calculatedFibNumber;
    uint public start = 3;
    uint public withdrawalCounter;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() public payable {
        owner = msg.sender;
    }

    function withdraw() public onlyOwner {
        withdrawalCounter += 1;
        calculatedFibNumber = FibonacciLib.fibonacci(start, withdrawalCounter);
        uint amount = calculatedFibNumber * 1 ether;
        require(address(this).balance >= amount);
        msg.sender.transfer(amount);
    }
}