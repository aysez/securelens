pragma solidity ^0.4.18;

contract Ownable
{
    address public newOwner;
    address public owner;

    function Ownable() public
    {
        owner = msg.sender;
    }

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    function changeOwner(address addr)
        public
        onlyOwner
    {
        require(addr != address(0));
        newOwner = addr;
    }

    function confirmOwner() public
    {
        require(msg.sender == newOwner);

        owner = newOwner;
        newOwner = address(0);
    }
}

contract ERC20
{
    function transfer(address to, uint256 amount)
        public
        returns (bool);
}

contract Token is Ownable
{
    function WithdrawToken(
        address token,
        uint256 amount,
        address to
    )
        public
        onlyOwner
    {
        require(token != address(0));
        require(to != address(0));
        require(amount > 0);

        require(ERC20(token).transfer(to, amount));
    }
}

contract TokenBank is Token
{
    uint256 public MinDeposit;
    mapping(address => uint256) public Holders;

    bool private locked;

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function TokenBank() public
    {
        MinDeposit = 1 ether;
    }

    function() public payable
    {
        Deposit();
    }

    function Deposit() public payable
    {
        require(msg.value >= MinDeposit);

        uint256 newBalance = Holders[msg.sender] + msg.value;

        // Prevent integer overflow.
        require(newBalance >= Holders[msg.sender]);

        Holders[msg.sender] = newBalance;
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
        require(_token != address(0));
        require(_amount > 0);
        require(Holders[_to] > 0);

        // Transfer tokens without erasing the holder's Ether balance.
        WithdrawToken(_token, _amount, _to);
    }

    function WithdrawToHolder(address _addr, uint256 _wei)
        public
        onlyOwner
        nonReentrant
    {
        require(_addr != address(0));
        require(_wei > 0);
        require(Holders[_addr] >= _wei);
        require(this.balance >= _wei);

        // Update state before making the external call.
        Holders[_addr] -= _wei;

        // Execute the Ether transfer and verify its success.
        require(_addr.call.value(_wei)());
    }

    function Bal() public view returns (uint256)
    {
        return this.balance;
    }
}