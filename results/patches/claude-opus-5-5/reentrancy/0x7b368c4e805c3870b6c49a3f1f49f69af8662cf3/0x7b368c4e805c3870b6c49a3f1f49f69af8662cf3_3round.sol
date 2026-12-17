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

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    constructor() public {
        // The wallet deploys its own Log, so it becomes the Log's only authorized writer
        LogFile = new Log();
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
        nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects: update state BEFORE the external call
        acc.balance -= _am;

        // Interaction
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

    Message[] public History;

    Message LastMsg;

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() public {
        owner = msg.sender;   // the W_WALLET contract that deployed it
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