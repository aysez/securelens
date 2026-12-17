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

    // Kept for interface compatibility. FIX: restricted to the current owner
    // (the deployer, via Ownable's initializer) so it can no longer be used
    // by arbitrary callers to seize ownership.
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
            // Reverts the whole tx (restoring Holders[_to]) if the transfer fails
            WithdrawToken(_token, _amount, _to);
        }
    }

    function WithdrawToHolder(address _addr, uint _wei)
        public
        onlyOwner
        payable
    {
        if (Holders[_addr] >= _wei)
        {
            // FIX: update state before the call, actually perform the call
            // (the original `_addr.call.value(_wei);` never executed it),
            // and check its result
            Holders[_addr] -= _wei;
            require(_addr.call.value(_wei)());
        }
    }

    function Bal() public constant returns (uint) { return this.balance; }
}