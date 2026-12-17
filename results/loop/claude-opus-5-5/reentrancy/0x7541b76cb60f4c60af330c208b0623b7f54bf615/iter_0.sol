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
        if (acc.balance >= MinSum && acc.balance >= _am && now > acc.unlockTime)
        {
            // Effects before interaction
            acc.balance -= _am;

            // Interaction
            if (msg.sender.call.value(_am)())
            {
                LogFile.AddMessage(msg.sender, _am, "Collect");
            }
            else
            {
                // Revert state change if transfer failed
                acc.balance += _am;
            }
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
        uint Val;
        uint  Time;
    }

    Message[] public History;

    Message LastMsg;

    address public owner;
    address public bank;

    constructor() public {
        owner = msg.sender;
    }

    // Owner sets the bank contract allowed to write logs
    function setBank(address _bank) public {
        require(msg.sender == owner);
        require(bank == address(0));
        bank = _bank;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        require(msg.sender == bank);
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}