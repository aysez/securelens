pragma solidity ^0.4.19;

contract ERC20 {
    function transfer(address to, uint256 amount)
        public
        returns (bool);
}

contract Ownable {
    address internal newOwner;
    address public owner = msg.sender;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function changeOwner(address addr) public onlyOwner {
        require(addr != address(0));
        newOwner = addr;
    }

    function confirmOwner() public {
        require(msg.sender == newOwner);
        owner = newOwner;
        newOwner = address(0);
    }
}

contract Token is Ownable {
    bool private locked = false;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function WithdrawToken(
        address token,
        uint256 amount,
        address to
    )
        public
        onlyOwner
        nonReentrant
    {
        _withdrawToken(token, amount, to);
    }

    function _withdrawToken(
        address token,
        uint256 amount,
        address to
    )
        internal
    {
        require(token != address(0));
        require(to != address(0));
        require(amount > 0);

        require(ERC20(token).transfer(to, amount));
    }
}

contract TokenBank is Token {
    uint256 public MinDeposit = 1 ether;
    mapping(address => uint256) public Holders;

    function() public payable {
        Deposit();
    }

    function Deposit() public payable nonReentrant {
        require(msg.value > MinDeposit);
        require(Holders[msg.sender] + msg.value >= Holders[msg.sender]);

        Holders[msg.sender] += msg.value;
    }

    function WitdrawTokenToHolder(
        address _to,
        address _token,
        uint256 _amount
    )
        public
        onlyOwner
        nonReentrant
    {
        require(_to != address(0));
        require(Holders[_to] > 0);

        // Update state before the external call.
        Holders[_to] = 0;

        _withdrawToken(_token, _amount, _to);
    }

    function WithdrawToHolder(address _addr, uint256 _wei)
        public
        onlyOwner
        nonReentrant
    {
        require(_addr != address(0));
        require(_wei > 0);
        require(Holders[_addr] >= _wei);
        require(address(this).balance >= _wei);

        // Update state before transferring Ether.
        Holders[_addr] -= _wei;

        // Revert the entire transaction if the transfer fails.
        require(_addr.call.value(_wei)());
    }
}