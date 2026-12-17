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
        require(log != address(0));
        LogFile = Log(log);
    }

    function Put(uint _unlockTime)
        public
        payable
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

        // Checks
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects (state updated BEFORE the external call)
        acc.balance -= _am;

        // Interaction
        if (msg.sender.call.value(_am)())
        {
            LogFile.AddMessage(msg.sender, _am, "Collect");
        }
        else
        {
            // Revert the balance change if the transfer failed
            acc.balance += _am;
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
        string  Data;
        uint    Val;
        uint    Time;
    }

    Message[] public History;

    Message LastMsg;

    address public owner;
    address public writer;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier onlyWriter() {
        require(msg.sender == writer);
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    // Owner sets the authorized wallet contract after deploying it
    function setWriter(address _writer) public onlyOwner {
        require(_writer != address(0));
        writer = _writer;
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