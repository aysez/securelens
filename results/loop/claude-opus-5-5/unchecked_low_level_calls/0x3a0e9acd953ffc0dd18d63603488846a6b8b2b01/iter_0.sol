pragma solidity ^0.4.18;

contract Ownable
{
    address public newOwner;
    address public owner = msg.sender;

    modifier onlyOwner
    {
        require(owner == msg.sender);
        _;
    }

    function changeOwner(address addr)
        public
        onlyOwner
    {
        require(addr != address(0));
        newOwner = addr;
    }

    function confirmOwner()
        public
    {
        require(msg.sender == newOwner);
        owner = newOwner;
        newOwner = address(0);
    }
}

contract Token is Ownable
{
    // FIX: removed the duplicate `address owner` that shadowed Ownable.owner

    function WithdrawToken(address token, uint256 amount, address to)
        public
        onlyOwner
    {
        // FIX: check the return value of the low-level call
        require(token.call(bytes4(keccak256("transfer(address,uint256)")), to, amount));
    }
}

contract TokenBank is Token
{
    uint public MinDeposit;
    mapping (address => uint) public Holders;

    // FIX: initialization moved to the constructor so it cannot be
    // called later by anyone to take ownership
    function TokenBank()
        public
    {
        owner = msg.sender;
        MinDeposit = 1 ether;
    }

    function()
        public
        payable
    {
        Deposit();
    }

    function Deposit()
        public
        payable
    {
        if (msg.value > MinDeposit)
        {
            Holders[msg.sender] += msg.value;
        }
    }

    function WitdrawTokenToHolder(address _to, address _token, uint _amount)
        public
        onlyOwner
    {
        if (Holders[_to] > 0)
        {
            Holders[_to] = 0;
            WithdrawToken(_token, _amount, _to);
        }
    }

    // FIX: not payable, checks the holder's balance (not the owner's),
    // updates state before the external call, and checks the call result
    function WithdrawToHolder(address _addr, uint _wei)
        public
        onlyOwner
    {
        require(_addr != address(0));
        require(Holders[_addr] >= _wei);

        Holders[_addr] -= _wei;
        require(_addr.call.value(_wei)());
    }

    function Bal() public constant returns (uint) { return this.balance; }
}