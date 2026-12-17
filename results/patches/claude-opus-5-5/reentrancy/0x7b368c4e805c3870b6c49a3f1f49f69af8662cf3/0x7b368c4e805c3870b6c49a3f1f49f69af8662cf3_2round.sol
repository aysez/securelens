pragma solidity ^0.4.25;

contract W_WALLET
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping (address => Holder) public Acc;

    Log public LogFile;

    uint public MinSum = 1 ether;

    constructor() public
    {
        // The wallet deploys its own logger, so the logger's code is known
        // and only this wallet is allowed to write to it.
        LogFile = new Log(address(this));
    }

    function Put(uint _unlockTime)
    public
    payable
    {
        Holder storage acc = Acc[msg.sender];
        acc.balance += msg.value;
        acc.unlockTime = _unlockTime > now ? _unlockTime : now;
        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    {
        Holder storage acc = Acc[msg.sender];

        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects: update state BEFORE the external call
        acc.balance -= _am;

        LogFile.AddMessage(msg.sender, _am, "Collect");

        // Interaction: send funds last. transfer() forwards only 2300 gas
        // and reverts the whole transaction (including the balance update) on failure.
        msg.sender.transfer(_am);
    }

    function()
    public
    payable
    {
        Put(0);
    }
}


contract Log
{
    struct Message
    {
        address Sender;
        string  Data;
        uint    Val;
        uint    Time;
    }

    address public writer;

    // Mapping + counter instead of a dynamic array whose length
    // can be grown by arbitrary callers
    mapping (uint => Message) public History;
    uint public HistoryCount;

    Message public LastMsg;

    modifier onlyWriter()
    {
        require(msg.sender == writer);
        _;
    }

    constructor(address _writer) public
    {
        require(_writer != address(0));
        writer = _writer;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyWriter
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;

        History[HistoryCount] = LastMsg;
        HistoryCount++;
    }
}