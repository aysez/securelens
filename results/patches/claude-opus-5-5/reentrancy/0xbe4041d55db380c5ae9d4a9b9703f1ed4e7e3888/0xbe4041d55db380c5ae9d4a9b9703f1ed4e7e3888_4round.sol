pragma solidity ^0.4.19;

contract MONEY_BOX
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping (address => Holder) public Acc;

    uint public MinSum;

    Log LogFile;

    address public owner;

    bool intitalized;

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    function MONEY_BOX()
    public
    {
        owner = msg.sender;
        // The contract makes its own log, so only this contract can write to it
        LogFile = new Log();
    }

    function SetMinSum(uint _val)
    public
    onlyOwner
    {
        require(!intitalized);
        MinSum = _val;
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

        // overflow checks
        require(acc.balance + msg.value >= acc.balance);
        require(now + _lockTime >= now);

        acc.balance += msg.value;
        if(now + _lockTime > acc.unlockTime) acc.unlockTime = now + _lockTime;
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

        // Interaction: if the call fails, revert everything (balance is restored)
        require(msg.sender.call.value(_am)());

        LogFile.AddMessage(msg.sender, _am, "Collect");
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
        uint Val;
        uint  Time;
    }

    address public owner;

    Message[] public History;

    Message LastMsg;

    function Log()
    public
    {
        owner = msg.sender;   // the MONEY_BOX contract that deployed this log
    }

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}