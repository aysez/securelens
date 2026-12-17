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
    bool private locked;

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function SetMinSum(uint _val)
    public
    {
        require(!intitalized);
        MinSum = _val;
    }

    function SetLogFile(address _log)
    public
    {
        require(!intitalized);
        Log = LogFile(_log);
    }

    function Initialized()
    public
    {
        intitalized = true;
    }

    function Put(uint _lockTime)
    public
    payable
    nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        acc.balance += msg.value;
        if (now + _lockTime > acc.unlockTime) {
            acc.unlockTime = now + _lockTime;
        }
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        if (acc.balance >= MinSum && acc.balance >= _am && now > acc.unlockTime) {
            acc.balance -= _am;
            msg.sender.transfer(_am);
            Log.AddMessage(msg.sender, _am, "Collect");
        }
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
        string Data;
        uint Val;
        uint Time;
    }

    mapping (uint => Message) public History;
    uint public HistoryCount;

    event MessageAdded(address indexed sender, uint val, string data, uint time);

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        History[HistoryCount] = Message({
            Sender: _adr,
            Data: _data,
            Val: _val,
            Time: now
        });
        HistoryCount++;
        MessageAdded(_adr, _val, _data, now);
    }
}