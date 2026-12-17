pragma solidity ^0.4.22;

contract FibonacciBalance {

    address public owner;

    uint public calculatedFibNumber;
    uint public start = 3;
    uint public withdrawalCounter;

    // Upper bound to keep computation and payouts sane
    uint public constant MAX_WITHDRAWALS = 50;

    event Withdrawal(address indexed to, uint amount, uint counter);
    event StartChanged(uint newStart);
    event Deposit(address indexed from, uint amount);

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() public payable {
        owner = msg.sender;
        calculatedFibNumber = fibonacci(0); // explicit initialization
    }

    function withdraw() public onlyOwner {
        require(withdrawalCounter < MAX_WITHDRAWALS);

        // Effects
        withdrawalCounter += 1;
        calculatedFibNumber = fibonacci(withdrawalCounter);

        uint amount = calculatedFibNumber * 1 ether;
        require(amount / 1 ether == calculatedFibNumber); // overflow check
        require(address(this).balance >= amount);

        // Interaction (recipient is restricted to the owner)
        owner.transfer(amount);

        emit Withdrawal(owner, amount, withdrawalCounter);
    }

    function setStart(uint _start) public onlyOwner {
        start = _start;
        emit StartChanged(_start);
    }

    // Iterative, gas-bounded Fibonacci computed in this contract's own context
    function fibonacci(uint n) internal view returns (uint) {
        uint a = start;
        uint b = start + 1;
        require(b > a); // overflow guard

        if (n == 0) return a;
        if (n == 1) return b;

        for (uint i = 2; i <= n; i++) {
            uint c = a + b;
            require(c >= b); // overflow guard
            a = b;
            b = c;
        }
        return b;
    }

    // Only accepts ETH; never forwards arbitrary calldata
    function() public payable {
        emit Deposit(msg.sender, msg.value);
    }
}