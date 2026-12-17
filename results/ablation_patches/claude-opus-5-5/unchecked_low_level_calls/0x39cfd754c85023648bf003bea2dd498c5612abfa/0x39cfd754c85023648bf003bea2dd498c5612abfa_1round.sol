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
    // Shadowing "address owner" removed: there is a single owner variable,
    // the one checked by onlyOwner.

    function WithdrawToken(address token, uint256 amount,address to)
    public 
    onlyOwner
    {
        // FIX: check the result of the low-level call; revert on failure
        require(token.call(bytes4(keccak256("transfer(address,uint256)")),to,amount));
    }
}

contract TokenBank is Token
{
    uint public MinDeposit;
    mapping (address => uint) public Holders;
    
    // Kept for interface compatibility. In the original, the owner assignment
    // here only hit the shadowed (unused) variable, so it never affected
    // authorization. It must NOT assign the real owner now, or anyone could
    // take over the contract.
    function initTokenBank()
    public
    {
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
        if(msg.value>MinDeposit)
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
            WithdrawToken(_token,_amount,_to);   // whole tx reverts if transfer fails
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
                // effects before interaction
                Holders[_addr]-=_wei;
                // FIX: actually perform the call and check its result;
                // on failure the balance deduction is rolled back
                require(_addr.call.value(_wei)());
            }
        }
    }
}