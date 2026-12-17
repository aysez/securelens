pragma solidity ^0.4.19;

contract ETH_FUND
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    uint lastBlock;

    function ETH_FUND(address _log)
    public
    {
        TransferLog = Log(_log);
    }

    function Deposit()
    public
    payable
    {
        if(msg.value > MinDeposit)
        {
            balances[msg.sender] += msg.value;
            TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
            lastBlock = block.number;
        }
    }

    function CashOut(uint _am)
    public
    {
        require(_am <= balances[msg.sender]);
        require(block.number > lastBlock);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        // Interaction: transfer forwards only 2300 gas and reverts on failure
        msg.sender.transfer(_am);

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function() public payable{}
}

contract Log
{
    address public owner;
    address public fund;

    event Message(address indexed Sender, string Data, uint Val, uint Time);

    function Log() public
    {
        owner = msg.sender;
    }

    // One-time binding of the fund contract allowed to write logs
    function setFund(address _fund) public
    {
        require(msg.sender == owner);
        require(fund == address(0));
        require(_fund != address(0));
        fund = _fund;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        require(msg.sender == fund);
        // Emit an event instead of pushing to an unbounded storage array
        Message(_adr, _data, _val, now);
    }
}