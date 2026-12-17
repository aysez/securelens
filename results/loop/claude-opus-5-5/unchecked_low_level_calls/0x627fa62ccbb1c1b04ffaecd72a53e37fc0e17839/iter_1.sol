pragma solidity ^0.4.19;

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
        if (msg.sender == newOwner)
        {
            owner = newOwner;
        }
    }

    modifier onlyOwner
    {
        if (owner == msg.sender) _;
    }
}

contract Token is Ownable
{
    // The duplicate "address owner" declaration is removed, so
    // onlyOwner and initTokenBank both use Ownable.owner.

    function WithdrawToken(address token, uint256 amount, address to)
    public
    onlyOwner
    {
        // FIX: check the low-level call's return value. If the token
        // transfer fails, the whole transaction reverts. That includes
        // the caller's earlier "Holders[_to] = 0".
        require(token.call(bytes4(keccak256("transfer(address,uint256)")), to, amount));
    }
}

contract TokenBank is Token
{
    uint public MinDeposit;
    mapping (address => uint) public Holders;

    // Same public interface as before. Only the current owner (the
    // deployer, set by Ownable) can run it, so others can't take ownership.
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

    function WithdrawToHolder(address _addr, uint _wei)
    public
    onlyOwner
    payable
    {
        if (Holders[_addr] > 0)
        {
            require(Holders[_addr] >= _wei);
            // Update the balance first, then send, and check the send.
            Holders[_addr] -= _wei;
            require(_addr.call.value(_wei)());
        }
    }
}