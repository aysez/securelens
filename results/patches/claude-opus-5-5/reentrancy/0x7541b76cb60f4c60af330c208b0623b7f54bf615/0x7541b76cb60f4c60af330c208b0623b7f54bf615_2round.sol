pragma solidity ^0.4.25;

contract U_BANK
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping (address => Holder) public Acc;

    Log LogFile;

    uint public MinSum = 2 ether;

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
        _put(_unlockTime);
    }

    function _put(uint _unlockTime)
    internal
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
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects (state updated BEFORE external call)
        acc.balance -= _am;
        LogFile.AddMessage(msg.sender, _am, "Collect");

        // Interaction
        msg.sender.transfer(_am);
    }

    function()
    public
    payable
    {
        require(!locked);
        locked = true;
        _put(0);
        locked = false;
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
        owner = msg.sender;
    }

    // Allows the deployer to authorize the bank contract as the only writer
    function setOwner(address _newOwner) public onlyOwner {
        require(_newOwner != address(0));
        owner = _newOwner;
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