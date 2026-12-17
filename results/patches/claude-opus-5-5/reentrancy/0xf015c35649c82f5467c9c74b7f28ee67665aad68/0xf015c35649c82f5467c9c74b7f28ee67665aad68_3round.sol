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

    constructor(address log) public {
        require(log != address(0));
        LogFile = Log(log);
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

        // Checks
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects: update state BEFORE the external call
        acc.balance -= _am;
        LogFile.AddMessage(msg.sender, _am, "Collect");

        // Interaction: limited gas, reverts (and restores state) on failure
        msg.sender.transfer(_am);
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
    address public bank;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier onlyBank() {
        require(msg.sender == bank);
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    // Authorize the bank contract once it has been deployed
    function setBank(address _bank) public onlyOwner {
        require(_bank != address(0));
        require(bank == address(0)); // can only be set once
        bank = _bank;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyBank
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}