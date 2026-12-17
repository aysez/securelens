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
        require(msg.sender == newOwner);
        owner = newOwner;
    }
}

contract Token is Ownable
{
    // removed shadowing "address owner" declaration

    function WithdrawToken(address token, uint256 amount, address to)
    public
    onlyOwner
    {
        // check the return value of the low-level call
        require(token.call(bytes4(keccak256("transfer(address,uint256)")), to, amount));
    }
}

contract TokenBank is Token
{
    uint public MinDeposit;
    mapping (address => uint) public Holders;

    // constructor instead of a publicly callable initializer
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
        // revert instead of silently keeping un-credited ether
        require(msg.value >= MinDeposit);
        Holders[msg.sender] += msg.value;
    }

    function WitdrawTokenToHolder(address _to, address _token, uint _amount)
    public
    onlyOwner
    {
        require(Holders[_to] > 0);
        Holders[_to] = 0;
        WithdrawToken(_token, _amount, _to);   // reverts entirely if transfer fails
    }

    function WithdrawToHolder(address _addr, uint _wei)
    public
    onlyOwner
    {
        require(Holders[_addr] > 0);
        require(Holders[_addr] >= _wei);

        // effects before interaction
        Holders[_addr] -= _wei;

        // actually execute the call and check its result
        require(_addr.call.value(_wei)());
    }
}