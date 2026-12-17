pragma solidity ^0.4.19;

contract MONEY_BOX
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping (address => Holder) public Acc;

    uint public MinSum;

    Log public LogFile;

    bool public initialized;

    address public owner;

    bool private locked;   // reentrancy guard

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier noReentrancy() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function MONEY_BOX() public {
        owner = msg.sender;
        // The box deploys its own log, so only this contract can write to it
        // and no external (possibly malicious) log can be injected.
        LogFile = new Log();
    }

    function SetMinSum(uint _val)
        public
        onlyOwner
    {
        require(!initialized);
        MinSum = _val;
    }

    function Initialized()
        public
        onlyOwner
    {
        initialized = true;
    }

    function Put(uint _lockTime)
        public
        payable
        noReentrancy
    {
        Holder storage acc = Acc[msg.sender];

        // overflow protection
        require(acc.balance + msg.value >= acc.balance);
        require(now + _lockTime >= now);

        acc.balance += msg.value;
        if (now + _lockTime > acc.unlockTime) {
            acc.unlockTime = now + _lockTime;
        }
        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        noReentrancy
    {
        Holder storage acc = Acc[msg.sender];

        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects BEFORE interaction (checks-effects-interactions)
        acc.balance -= _am;

        // Interaction: transfer() forwards only 2300 gas and reverts on failure
        msg.sender.transfer(_am);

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
        uint    Val;
        uint    Time;
    }

    Message[] public History;

    Message LastMsg;

    address public owner;   // the MONEY_BOX contract that created this log

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log() public {
        owner = msg.sender;
    }

    function AddMessage(address _adr, uint _val, string _data)
        public
        onlyOwner
    {
        LastMsg.Sender = _adr;
        LastMsg.Time   = now;
        LastMsg.Val    = _val;
        LastMsg.Data   = _data;
        History.push(LastMsg);
    }
}