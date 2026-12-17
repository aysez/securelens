pragma solidity ^0.4.19;

contract Ownable
{
    address newOwner;
    address owner = msg.sender;

    modifier onlyOwner
    {
        require(owner == msg.sender);
        _;
    }

    function changeOwner(address addr)
    public
    onlyOwner
    {
        newOwner = addr;
    }

    function confirmOwner()
    public
    {
        require(msg.sender == newOwner);
        owner = newOwner;
    }
}

contract Token is Ownable
{
    // Removed the shadowing "address owner" declaration.
    // The contract now uses Ownable.owner only.

    function WithdrawToken(address token, uint256 amount, address to)
    public
    onlyOwner
    {
        // Check the return value of the low-level call.
        require(token.call(bytes4(keccak256("transfer(address,uint256)")), to, amount));
    }
}

contract TokenBank is Token
{
    uint public MinDeposit;
    mapping (address => uint) public Holders;

    // Constructor replaces the public initTokenBank(), which anyone could
    // call to take ownership.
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

    function WithdrawToHolder(address _addr, uint _wei)
    public
    onlyOwner
    {
        require(Holders[_addr] > 0);
        require(Holders[_addr] >= _wei);

        // Effects before interaction (checks-effects-interactions).
        Holders[_addr] -= _wei;

        // Interaction last, and its result is checked.
        // If the call fails, the transaction reverts and the balance change is undone.
        require(_addr.call.value(_wei)());
    }
}