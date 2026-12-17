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
    // The shadowing "address owner" declaration is removed; Ownable.owner
    // (set to the deployer) is the single source of truth for ownership.

    function WithdrawToken(address token, uint256 amount, address to)
    public
    onlyOwner
    {
        // FIX: the result of the low-level call is checked. If the token
        // transfer fails, the whole transaction reverts (including any
        // bookkeeping done by the caller, e.g. Holders[_to] = 0).
        require(token.call(bytes4(keccak256("transfer(address,uint256)")), to, amount));
    }
}

contract TokenBank is Token
{
    uint public MinDeposit;
    mapping (address => uint) public Holders;

    ///Constructor (kept as a public initialiser for interface compatibility)
    function initTokenBank()
    public
    {
        // Ownership is NOT reassigned here; it was fixed at deployment.
        // (In the original, this wrote only to the unused shadow variable,
        // so it never granted onlyOwner rights; this preserves that.)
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
            // Reverts (restoring Holders[_to]) if the token transfer fails.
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
            // Effects before interaction.
            Holders[_addr] -= _wei;
            // FIX: the call's result is checked; on failure the transaction
            // reverts and the balance update above is undone.
            require(_addr.call.value(_wei)());
        }
    }
}