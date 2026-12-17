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

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function PENNY_BY_PENNY() public {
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
    {
        Holder storage acc = Acc[msg.sender];

        // overflow protection
        require(acc.balance + msg.value >= acc.balance);
        require(now + _lockTime >= now);

        acc.balance += msg.value;
        if (now + _lockTime > acc.unlockTime) acc.unlockTime = now + _lockTime;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    {
        Holder storage acc = Acc[msg.sender];
        require(acc.balance >= MinSum && acc.balance >= _am && now > acc.unlockTime);

        // Effects: update state BEFORE the external call
        acc.balance -= _am;

        // Interaction: transfer() forwards only 2300 gas and reverts on failure
        msg.sender.transfer(_am);

        Log.AddMessage(msg.sender, _am, "Collect");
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
        uint Val;
        uint  Time;
    }

    Message[] public History;

    Message LastMsg;

    address public owner;
    address public writer;

    function LogFile() public {
        owner = msg.sender;
    }

    // Owner sets the only contract allowed to write logs (e.g. the PENNY_BY_PENNY address)
    function SetWriter(address _writer) public {
        require(msg.sender == owner);
        writer = _writer;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        require(msg.sender == writer);

        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}