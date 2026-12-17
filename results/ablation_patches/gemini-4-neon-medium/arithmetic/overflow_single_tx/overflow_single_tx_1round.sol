pragma solidity ^0.4.23;

library SafeMath {
    function add(uint256 a, uint256 b) internal pure returns (uint256) {
        uint256 c = a + b;
        require(c >= a, "Addition overflow");
        return c;
    }

    function sub(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b <= a, "Subtraction underflow");
        return a - b;
    }

    function mul(uint256 a, uint256 b) internal pure returns (uint256) {
        if (a == 0) {
            return 0;
        }
        uint256 c = a * b;
        require(c / a == b, "Multiplication overflow");
        return c;
    }
}

contract IntegerOverflowSingleTransaction {
    using SafeMath for uint256;

    uint public count = 1;

    // ADD overflow with result stored in state variable.
    function overflowaddtostate(uint256 input) public {
        count = count.add(input);
    }

    // MUL overflow with result stored in state variable.
    function overflowmultostate(uint256 input) public {
        count = count.mul(input);
    }

    // Underflow with result stored in state variable.
    function underflowtostate(uint256 input) public {
        count = count.sub(input);
    }

    // ADD Overflow, no effect on state.
    function overflowlocalonly(uint256 input) public {
        uint res = count.add(input);
    }

    // MUL Overflow, no effect on state.
    function overflowmulocalonly(uint256 input) public {
        uint res = count.mul(input);
    }

    // Underflow, no effect on state.
    function underflowlocalonly(uint256 input) public {
        uint res = count.sub(input);
    }
}