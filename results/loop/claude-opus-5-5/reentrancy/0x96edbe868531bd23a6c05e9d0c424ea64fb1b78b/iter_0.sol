pragma solidity ^0.4.19;

contract PENNY_BY_PENNY
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping (address => Holder) public Acc;

    uint public MinSum;

    LogFile Log;

    bool intitalized;

    address public owner;

    bool private locked;

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function PENNY_BY_PENNY()
    public
    {
        owner = msg.sender;
    }

    function SetMinSum(uint _val)
    public
    onlyOwner
    {
        require(!intitalized);
        MinSum = _val;
    }

    function SetLogFile(address _log)
    public
    onlyOwner
    {
        require(!intitalized);
        require(_log != address(0));
        Log = LogFile(_log);
    }

    function Initialized()
    public
    onlyOwner
    {
        require(address(Log) != address(0));
        intitalized = true;
    }

    function Put(uint _lockTime)
    public
    payable
    nonReentrant
    {
        require(intitalized);
        Holder storage acc = Acc[msg.sender];

        uint newBalance = acc.balance + msg.value;
        require(newBalance >= acc.balance);           // overflow check
        acc.balance = newBalance;

        uint newUnlock = now + _lockTime;
        require(newUnlock >= now);                    // overflow check
        if (newUnlock > acc.unlockTime) acc.unlockTime = newUnlock;

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        require(intitalized);
        Holder storage acc = Acc[msg.sender];

        // Checks
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects (state updated BEFORE the external call)
        acc.balance -= _am;

        // Interactions
        Log.AddMessage(msg.sender, _am, "Collect");
        msg.sender.transfer(_am);                     // reverts on failure, restores balance
    }

    function()
    public
    payable
    {
        Put(0);
    }
}


contract LogFile
{
    struct Message
    {
        address Sender;
        string  Data;
        uint    Val;
        uint    Time;
    }

    Message[] public History;

    Message LastMsg;

    address public owner;
    address public writer;

    function LogFile()
    public
    {
        owner = msg.sender;
    }

    function SetWriter(address _writer)
    public
    {
        require(msg.sender == owner);
        require(writer == address(0));                // can be set only once
        writer = _writer;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        require(msg.sender == writer);                // only the bank contract may log
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}