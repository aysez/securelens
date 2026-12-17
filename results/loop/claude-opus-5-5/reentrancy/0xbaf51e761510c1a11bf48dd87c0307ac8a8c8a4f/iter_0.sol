pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    function ETH_VAULT(address _log)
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
        }
    }

    function CashOut(uint _am)
    public
    {
        // Checks
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects (state updated BEFORE the external call)
        balances[msg.sender] -= _am;

        // Interactions
        msg.sender.transfer(_am);   // reverts on failure, forwards only 2300 gas

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function() public payable{}
}

contract Log
{
    address public owner;

    struct Message
    {
        address Sender;
        string  Data;
        uint    Val;
        uint    Time;
    }

    Message public LastMsg;

    event MessageLogged(address indexed Sender, string Data, uint Val, uint Time);

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    function Log()
    public
    {
        owner = msg.sender;
    }

    function setOwner(address _newOwner)
    public
    onlyOwner
    {
        require(_newOwner != address(0));
        owner = _newOwner;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        LastMsg.Sender = _adr;
        LastMsg.Time   = now;
        LastMsg.Val    = _val;
        LastMsg.Data   = _data;

        // History is kept in event logs instead of an unbounded storage array
        MessageLogged(_adr, _data, _val, now);
    }
}