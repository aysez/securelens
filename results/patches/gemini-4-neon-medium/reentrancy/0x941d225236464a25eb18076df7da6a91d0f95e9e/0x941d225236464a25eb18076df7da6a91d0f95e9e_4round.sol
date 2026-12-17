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
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit()
    public
    payable
    {
        if(msg.value > MinDeposit)
        {
            balances[msg.sender] += msg.value;
            lastBlock = block.number;
            TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
        }
    }

    function CashOut(uint _am)
    public
    {
        if(_am <= balances[msg.sender] && block.number > lastBlock)
        {
            balances[msg.sender] -= _am;
            msg.sender.transfer(_am);
            TransferLog.AddMessage(msg.sender, _am, "CashOut");
        }
    }

    function() public payable {}
}

contract Log
{
    struct Message
    {
        address Sender;
        string  Data;
        uint Val;
        uint Time;
    }

    mapping (uint => Message) public History;
    uint public historyCount;

    event MessageAdded(address indexed Sender, string Data, uint Val, uint Time);

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        History[historyCount] = Message(_adr, _data, _val, now);
        historyCount++;
        MessageAdded(_adr, _data, _val, now);
    }
}