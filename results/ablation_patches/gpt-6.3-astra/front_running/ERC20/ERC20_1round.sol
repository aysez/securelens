pragma solidity ^0.4.24;

library SafeMath {
    function mul(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
        if (a == 0) {
            return 0;
        }

        uint256 c = a * b;
        require(c / a == b);
        return c;
    }

    function div(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
        require(b > 0);
        return a / b;
    }

    function sub(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
        require(b <= a);
        return a - b;
    }

    function add(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
        uint256 c = a + b;
        require(c >= a);
        return c;
    }

    function mod(uint256 a, uint256 b)
        internal pure returns (uint256)
    {
        require(b != 0);
        return a % b;
    }
}

contract ERC20 {
    using SafeMath for uint256;

    event Transfer(
        address indexed from,
        address indexed to,
        uint256 value
    );

    event Approval(
        address indexed owner,
        address indexed spender,
        uint256 value
    );

    mapping(address => uint256) private _balances;

    mapping(address => mapping(address => uint256)) private _allowed;

    uint256 private _totalSupply;

    // Remains true after the spender exhausts an allowance.
    // Only an owner-authorized reset can clear it.
    mapping(address => mapping(address => bool))
        private _approvalActive;

    constructor(uint256 initialSupply) public {
        _totalSupply = initialSupply;
        _balances[msg.sender] = initialSupply;

        emit Transfer(address(0), msg.sender, initialSupply);
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address owner)
        public view returns (uint256)
    {
        return _balances[owner];
    }

    function allowance(address owner, address spender)
        public view returns (uint256)
    {
        return _allowed[owner][spender];
    }

    function transfer(address to, uint256 value)
        public returns (bool)
    {
        require(to != address(0));
        require(value <= _balances[msg.sender]);

        _balances[msg.sender] = _balances[msg.sender].sub(value);
        _balances[to] = _balances[to].add(value);

        emit Transfer(msg.sender, to, value);
        return true;
    }

    function approve(address spender, uint256 value)
        public returns (bool)
    {
        require(spender != address(0));

        // A spender cannot enable a replacement approval
        // by exhausting the existing allowance.
        require(
            value == 0 ||
            !_approvalActive[msg.sender][spender]
        );

        _allowed[msg.sender][spender] = value;
        _approvalActive[msg.sender][spender] = (value != 0);

        emit Approval(msg.sender, spender, value);
        return true;
    }

    function increaseAllowance(address spender, uint256 addedValue)
        public returns (bool)
    {
        require(spender != address(0));

        uint256 newAllowance =
            _allowed[msg.sender][spender].add(addedValue);

        _allowed[msg.sender][spender] = newAllowance;

        if (addedValue != 0) {
            _approvalActive[msg.sender][spender] = true;
        }

        emit Approval(msg.sender, spender, newAllowance);
        return true;
    }

    function decreaseAllowance(address spender, uint256 subtractedValue)
        public returns (bool)
    {
        require(spender != address(0));

        uint256 newAllowance =
            _allowed[msg.sender][spender].sub(subtractedValue);

        _allowed[msg.sender][spender] = newAllowance;

        // An explicit reduction to zero revokes the approval.
        if (newAllowance == 0 && subtractedValue != 0) {
            _approvalActive[msg.sender][spender] = false;
        }

        emit Approval(msg.sender, spender, newAllowance);
        return true;
    }

    function transferFrom(address from, address to, uint256 value)
        public returns (bool)
    {
        require(from != address(0));
        require(to != address(0));
        require(value <= _balances[from]);
        require(value <= _allowed[from][msg.sender]);

        _allowed[from][msg.sender] =
            _allowed[from][msg.sender].sub(value);

        _balances[from] = _balances[from].sub(value);
        _balances[to] = _balances[to].add(value);

        // Spending never clears the owner's approval state.
        emit Transfer(from, to, value);
        emit Approval(from, msg.sender, _allowed[from][msg.sender]);

        return true;
    }
}