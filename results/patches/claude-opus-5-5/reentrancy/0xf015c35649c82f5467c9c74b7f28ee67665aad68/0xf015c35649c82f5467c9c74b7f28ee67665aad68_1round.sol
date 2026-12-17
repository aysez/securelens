pragma solidity ^0.4.25;

contract MY_BANK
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

    constructor() public {
        // The bank deploys its own Log, so only this bank can write to it.
        LogFile = new Log();
    }

    function Put(uint _unlockTime)
    public
    payable
    nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        acc.balance += msg.value;
        require(acc.balance >= msg.value); // overflow check
        acc.unlockTime = _unlockTime > now ? _unlockTime : now;
        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        Holder storage acc = Acc[msg.sender];

        // Checks
        require(_am > 0);
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects: update state BEFORE the external call
        acc.balance -= _am;
        LogFile.AddMessage(msg.sender, _am, "Collect");

        // Interaction
        msg.sender.transfer(_am);
    }

    function()
    public
    payable
    {
        Put(0);
    }

    function getLog() public view returns (address) {
        return address(LogFile);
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

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() public {
        owner = msg.sender; // the MY_BANK contract that deployed this Log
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

    function HistoryLength() public view returns (uint) {
        return History.length;
    }
}