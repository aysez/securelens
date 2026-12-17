pragma solidity ^0.4.23;

library SafeMath {
    function add(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
        uint256 c = a + b;
        require(c >= a, "Addition overflow");
        return c;
    }

    function sub(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
        require(b <= a, "Subtraction underflow");
        return a - b;
    }

    function mul(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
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

    uint256 public count = 1;

    function overflowaddtostate(uint256 input) public {
        count = count.add(input);
    }

    function overflowmultostate(uint256 input) public {
        count = count.mul(input);
    }

    function underflowtostate(uint256 input) public {
        count = count.sub(input);
    }

    function overflowlocalonly(uint256 input)
        public view returns (uint256)
    {
        return count.add(input);
    }

    function overflowmulocalonly(uint256 input)
        public view returns (uint256)
    {
        return count.mul(input);
    }

    function underflowlocalonly(uint256 input)
        public view returns (uint256)
    {
        return count.sub(input);
    }
}