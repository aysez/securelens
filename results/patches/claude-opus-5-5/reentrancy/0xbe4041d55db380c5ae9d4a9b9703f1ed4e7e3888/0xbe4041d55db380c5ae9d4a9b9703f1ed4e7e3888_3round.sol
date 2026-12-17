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

    function MONEY_BOX()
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
        LogFile = Log(_log);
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
        _put(_lockTime);
    }

    function _put(uint _lockTime)
    internal
    {
        Holder storage acc = Acc[msg.sender];

        // overflow-safe balance update
        require(acc.balance + msg.value >= acc.balance);
        acc.balance += msg.value;

        // overflow-safe unlock time computation
        uint newUnlock = now + _lockTime;
        require(newUnlock >= now);
        if (newUnlock > acc.unlockTime) acc.unlockTime = newUnlock;

        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        Holder storage acc = Acc[msg.sender];

        // Checks
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects (state updated BEFORE the external call)
        acc.balance -= _am;

        // Interactions
        require(msg.sender.call.value(_am)());

        LogFile.AddMessage(msg.sender, _am, "Collect");
    }

    function()
    public
    payable
    nonReentrant
    {
        _put(0);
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

    Message[] public History;

    Message LastMsg;

    address public owner;
    address public moneyBox;

    function Log()
    public
    {
        owner = msg.sender;
    }

    // Register the single MONEY_BOX contract that is allowed to write logs
    function SetMoneyBox(address _box)
    public
    {
        require(msg.sender == owner);
        require(moneyBox == address(0));
        require(_box != address(0));
        moneyBox = _box;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        // Only the authorized MONEY_BOX contract may append to History,
        // so arbitrary users cannot grow the array at will.
        require(msg.sender == moneyBox);

        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}