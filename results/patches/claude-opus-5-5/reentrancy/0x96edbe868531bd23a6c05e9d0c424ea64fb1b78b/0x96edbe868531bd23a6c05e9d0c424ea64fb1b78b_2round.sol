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
        Log = LogFile(_log);
    }

    function Initialized()
    public
    onlyOwner
    {
        intitalized = true;
    }

    function Put(uint _lockTime)
    public
    payable
    nonReentrant
    {
        _put(msg.sender, msg.value, _lockTime);
    }

    function _put(address _sender, uint _value, uint _lockTime)
    internal
    {
        require(_value > 0);
        Holder storage acc = Acc[_sender];
        require(acc.balance + _value >= acc.balance);      // overflow check
        acc.balance += _value;
        require(now + _lockTime >= now);                   // overflow check
        if (now + _lockTime > acc.unlockTime) acc.unlockTime = now + _lockTime;
        Log.AddMessage(_sender, _value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        require(_am > 0);
        require(acc.balance >= MinSum && acc.balance >= _am && now > acc.unlockTime);

        // Effects: update state BEFORE the external interaction
        acc.balance -= _am;

        // Interaction
        msg.sender.transfer(_am);   // reverts on failure, forwards only 2300 gas

        Log.AddMessage(msg.sender, _am, "Collect");
    }

    function()
    public
    payable
    {
        require(!locked);
        _put(msg.sender, msg.value, 0);
    }
}


contract LogFile
{
    struct Message
    {
        address Sender;
        string  Data;
        uint Val;
        uint  Time;
    }

    Message[] public History;

    Message LastMsg;

    address public writer;

    function LogFile(address _writer)
    public
    {
        writer = _writer;
    }

    modifier onlyWriter()
    {
        require(msg.sender == writer);
        _;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyWriter
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}