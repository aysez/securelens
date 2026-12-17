pragma solidity ^0.4.19;

contract PENNY_BY_PENNY
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping(address => Holder) public Acc;

    uint public MinSum;
    LogFile Log;

    address public owner;
    bool private initialized;
    bool private locked;

    function PENNY_BY_PENNY() public
    {
        owner = msg.sender;
    }

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function SetMinSum(uint _val) public
    {
        require(!initialized);
        MinSum = _val;
    }

    function SetLogFile(address _log) public
    {
        require(!initialized);
        Log = LogFile(_log);
    }

    function Initialized() public
    {
        initialized = true;
    }

    function Put(uint _lockTime) public payable
    {
        Holder storage acc = Acc[msg.sender];

        acc.balance += msg.value;

        if (now + _lockTime > acc.unlockTime)
        {
            acc.unlockTime = now + _lockTime;
        }

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am) public payable nonReentrant
    {
        Holder storage acc = Acc[msg.sender];

        if (
            acc.balance >= MinSum &&
            acc.balance >= _am &&
            now > acc.unlockTime
        )
        {
            // Update accounting before transferring Ether.
            acc.balance -= _am;

            if (msg.sender.call.value(_am)())
            {
                Log.AddMessage(msg.sender, _am, "Collect");
            }
            else
            {
                // Restore the balance if the transfer fails.
                acc.balance += _am;
            }
        }
    }

    function() public payable
    {
        Put(0);
    }
}

contract LogFile
{
    struct MessageRecord
    {
        address Sender;
        string Data;
        uint Val;
        uint Time;
    }

    MessageRecord[] public History;
    MessageRecord private LastMsg;

    event Message(
        address indexed Sender,
        string Data,
        uint Val,
        uint Time
    );

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;

        History.push(LastMsg);

        Message(_adr, _data, _val, now);
    }
}