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
        // The wallet deploys its own Log, so the log cannot be swapped for a
        // malicious contract and only this wallet can write to it.
        LogFile = new Log();
    }

    function Put(uint _unlockTime)
    public
    payable
    nonReentrant
    {
        _put(_unlockTime);
    }

    function _put(uint _unlockTime)
    internal
    {
        Holder storage acc = Acc[msg.sender];
        require(acc.balance + msg.value >= acc.balance); // overflow check
        acc.balance += msg.value;
        acc.unlockTime = _unlockTime > now ? _unlockTime : now;
        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        require(_am > 0);
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects: update state BEFORE the external call
        acc.balance -= _am;
        LogFile.AddMessage(msg.sender, _am, "Collect");

        // Interaction: last step, and revert everything if it fails
        require(msg.sender.call.value(_am)());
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
        owner = msg.sender; // the X_WALLET that deployed this Log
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