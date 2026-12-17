pragma solidity ^0.4.25;

contract X_WALLET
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
        // The wallet deploys and owns its own log, so a malicious log
        // contract cannot be injected and only this wallet can write to it.
        LogFile = new Log();
    }

    function Put(uint _unlockTime)
        public
        payable
        nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        acc.balance += msg.value;
        require(acc.balance >= msg.value); // overflow guard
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

        // Effects: update state before the external call
        acc.balance -= _am;
        LogFile.AddMessage(msg.sender, _am, "Collect");

        // Interaction: transfer() forwards only 2300 gas and reverts on failure
        msg.sender.transfer(_am);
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

    address public owner;

    Message[] public History;

    Message LastMsg;

    constructor() public {
        owner = msg.sender;
    }

    modifier onlyOwner() {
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