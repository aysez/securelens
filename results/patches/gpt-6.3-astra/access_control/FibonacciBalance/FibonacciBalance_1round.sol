pragma solidity ^0.4.22;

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
        calculatedFibNumber = start;
        withdrawalCounter = 0;
    }

    function withdraw() public onlyOwner {
        require(withdrawalCounter < uint(-1));
        withdrawalCounter += 1;

        calculatedFibNumber = fibonacci(withdrawalCounter);

        // Prevent multiplication overflow.
        require(calculatedFibNumber <= uint(-1) / 1 ether);

        uint amount = calculatedFibNumber * 1 ether;

        require(address(this).balance >= amount);

        owner.transfer(amount);
    }

    function fibonacci(uint n) internal view returns (uint) {
        uint a = start;
        uint b = start + 1;

        if (n == 0) {
            return a;
        }

        for (uint i = 1; i < n; i++) {
            // Prevent addition overflow.
            require(a <= uint(-1) - b);

            uint next = a + b;
            a = b;
            b = next;
        }

        return b;
    }

    // Accept Ether without executing arbitrary external code.
    function() external payable {
        require(msg.data.length == 0);
    }
}