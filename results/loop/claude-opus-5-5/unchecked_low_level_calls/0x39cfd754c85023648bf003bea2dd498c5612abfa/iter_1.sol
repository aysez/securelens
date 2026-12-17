pragma solidity ^0.4.18;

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
        if (msg.sender == newOwner)
        {
            owner = newOwner;
        }
    }
}

contract Token is Ownable
{
    // The shadowing "address owner" declaration is removed so that
    // onlyOwner and initTokenBank use the same owner variable.

    function WithdrawToken(address token, uint256 amount, address to)
    public
    onlyOwner
    {
        // FIX: check the return value of the low-level call.
        // A failing token transfer now reverts the whole transaction.
        require(token.call(bytes4(keccak256("transfer(address,uint256)")), to, amount));
    }
}

contract TokenBank is Token
{
    uint public MinDeposit;
    mapping (address => uint) public Holders;

    // Kept as a public function to preserve the interface.
    // Restricted to the current owner (the deployer by default),
    // so arbitrary callers can no longer take over ownership.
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
            // Reverts entirely (restoring Holders[_to]) if the transfer fails.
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
            if (Holders[_addr] >= _wei)
            {
                // Effects before interaction.
                Holders[_addr] -= _wei;
                // FIX: actually perform the call and check its result.
                require(_addr.call.value(_wei)());
            }
        }
    }
}