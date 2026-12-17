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
        require(owner == msg.sender);
        _;
    }
}

contract Token is Ownable
{
    function WithdrawToken(address token, uint256 amount, address to)
    public
    onlyOwner
    {
        bool success = token.call(bytes4(keccak256("transfer(address,uint256)")), to, amount);
        require(success);
        bool returnOk = true;
        assembly {
            switch returndatasize()
            case 0 {
                returnOk := 1
            }
            case 32 {
                returndatacopy(0, 0, 32)
                returnOk := iszero(iszero(mload(0)))
            }
            default {
                returnOk := 0
            }
        }
        require(returnOk);
    }
}

contract TokenBank is Token
{
    uint public MinDeposit;
    mapping (address => uint) public Holders;

    ///Constructor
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
        if (Holders[_addr] > 0 && Holders[_addr] >= _wei)
        {
            Holders[_addr] -= _wei;
            require(_addr.call.value(_wei)());
        }
    }
}