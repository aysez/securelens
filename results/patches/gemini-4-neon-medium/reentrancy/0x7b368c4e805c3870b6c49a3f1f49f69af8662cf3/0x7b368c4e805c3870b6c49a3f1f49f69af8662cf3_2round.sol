pragma solidity ^0.4.25;

contract W_WALLET
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping (address => Holder) public Acc;

    Log LogFile;

    uint public MinSum = 1 ether;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    constructor(address log) public {
        LogFile = Log(log);
    }

    function Put(uint _unlockTime)
        public
        payable
        nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        require(acc.balance + msg.value >= acc.balance);
        acc.balance += msg.value;
        acc.unlockTime = _unlockTime > now ? _unlockTime : now;
        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        if (acc.balance >= MinSum && acc.balance >= _am && now > acc.unlockTime)
        {
            acc.balance -= _am;
            msg.sender.transfer(_am);
            LogFile.AddMessage(msg.sender, _am, "Collect");
        }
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
        string Data;
        uint Val;
        uint Time;
    }

    mapping (uint => Message) public History;
    uint public HistoryCount;

    Message LastMsg;

    event MessageAdded(address indexed sender, uint val, string data, uint time);

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History[HistoryCount] = LastMsg;
        HistoryCount++;
        emit MessageAdded(_adr, _val, _data, now);
    }
}