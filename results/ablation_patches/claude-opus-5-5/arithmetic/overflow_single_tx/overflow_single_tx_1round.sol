pragma solidity ^0.4.23;

library SafeMath {
    function mul(uint256 a, uint256 b) internal pure returns (uint256) {
        if (a == 0) {
            return 0;
        }
        uint256 c = a * b;
        require(c / a == b);
        return c;
    }

    function sub(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b <= a);
        return a - b;
    }

    function add(uint256 a, uint256 b) internal pure returns (uint256) {
        uint256 c = a + b;
        require(c >= a);
        return c;
    }
}

contract IntegerOverflowSingleTransaction {
    using SafeMath for uint256;

    uint public count = 1;

    // ADD with result stored in state variable (overflow-checked).
    function overflowaddtostate(uint256 input) public {
        count = count.add(input);
    }

    // MUL with result stored in state variable (overflow-checked).
    function overflowmultostate(uint256 input) public {
        count = count.mul(input);
    }

    // SUB with result stored in state variable (underflow-checked).
    function underflowtostate(uint256 input) public {
        count = count.sub(input);
    }

    // ADD, no effect on state (overflow-checked).
    function overflowlocalonly(uint256 input) public {
        uint res = count.add(input);
        res;
    }

    // MUL, no effect on state (overflow-checked).
    function overflowmulocalonly(uint256 input) public {
        uint res = count.mul(input);
        res;
    }

    // SUB, no effect on state (underflow-checked).
    function underflowlocalonly(uint256 input) public {
        uint res = count.sub(input);
        res;
    }
}