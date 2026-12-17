pragma solidity ^0.4.25;

contract W_WALLET
{
    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function Put(uint _unlockTime)
        public
        payable
        nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        acc.balance += msg.value;
        acc.unlockTime = _unlockTime > now ? _unlockTime : now;
        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        payable
        nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        if (acc.balance >= MinSum && acc.balance >= _am && now > acc.unlockTime)
        {
            acc.balance -= _am;
            require(msg.sender.call.value(_am)());
            LogFile.AddMessage(msg.sender, _am, "Collect");
        }
    }

    function()
        public
        payable
    {
        Put(0);
    }

    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping (address => Holder) public Acc;

    Log LogFile;

    uint public MinSum = 1 ether;

    constructor(address log) public {
        LogFile = Log(log);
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
    uint public HistoryLength;

    event MessageAdded(address indexed Sender, uint Val, string Data, uint Time);

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        History[HistoryLength] = Message({
            Sender: _adr,
            Data: _data,
            Val: _val,
            Time: now
        });
        HistoryLength++;
        emit MessageAdded(_adr, _val, _data, now);
    }
}