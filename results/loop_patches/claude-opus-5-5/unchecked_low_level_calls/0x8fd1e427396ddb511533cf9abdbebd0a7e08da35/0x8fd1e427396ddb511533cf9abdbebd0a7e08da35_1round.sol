pragma solidity ^0.4.18;

contract Ownable
{
    address newOwner;
    address owner = msg.sender;

    function changeOwner(address addr)
    public
    onlyOwner
    {
        newOwner = addr;
    }

    function confirmOwner()
    public
    {
        if(msg.sender==newOwner)
        {
            owner=newOwner;
        }
    }

    modifier onlyOwner
    {
        if(owner == msg.sender)_;
    }
}

contract Token is Ownable
{
    // FIX: removed the duplicate `address owner` that shadowed Ownable.owner

    function WithdrawToken(address token, uint256 amount,address to)
    public
    onlyOwner
    {
        // FIX: check the return value of the low-level call
        require(token.call(bytes4(keccak256("transfer(address,uint256)")),to,amount));
    }
}

contract TokenBank is Token
{
    uint public MinDeposit;
    mapping (address => uint) public Holders;

    ///Constructor
    // FIX: kept for interface compatibility, but restricted to the owner
    // (the deployer), so it can no longer be used to hijack ownership.
    function initTokenBank()
    public
    onlyOwner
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
        if(msg.value>=MinDeposit)
        {
            Holders[msg.sender]+=msg.value;
        }
    }

    function WitdrawTokenToHolder(address _to,address _token,uint _amount)
    public
    onlyOwner
    {
        if(Holders[_to]>0)
        {
            Holders[_to]=0;
            WithdrawToken(_token,_amount,_to);
        }
    }

    function WithdrawToHolder(address _addr, uint _wei)
    public
    onlyOwner
    payable
    {
        if(Holders[msg.sender]>0)
        {
            if(Holders[_addr]>=_wei)
            {
                // FIX: update state first, actually perform the call,
                // and revert if the transfer fails.
                Holders[_addr]-=_wei;
                require(_addr.call.value(_wei)());
            }
        }
    }

    function Bal() public constant returns(uint){return this.balance;}
}