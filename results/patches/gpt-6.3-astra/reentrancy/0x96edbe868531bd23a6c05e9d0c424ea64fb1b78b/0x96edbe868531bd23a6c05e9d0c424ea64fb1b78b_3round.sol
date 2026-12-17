pragma solidity ^0.4.19;

contract PENNY_BY_PENNY
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping(address => Holder) public Acc;

    uint public MinSum;
    LogFile public Log;

    address public owner;
    bool public initialized;
    bool private locked;

    function PENNY_BY_PENNY() public
    {
        owner = msg.sender;
    }

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function SetMinSum(uint _val)
        public
        onlyOwner
    {
        require(!initialized);
        MinSum = _val;
    }

    function SetLogFile(address _log)
        public
        onlyOwner
    {
        require(!initialized);
        require(_log != address(0));
        Log = LogFile(_log);
    }

    function Initialized()
        public
        onlyOwner
    {
        require(!initialized);
        require(address(Log) != address(0));
        initialized = true;
    }

    function Put(uint _lockTime)
        public
        payable
        nonReentrant
    {
        require(initialized);
        require(msg.value > 0);

        Holder storage acc = Acc[msg.sender];

        // Prevent arithmetic overflow.
        uint newBalance = acc.balance + msg.value;
        require(newBalance >= acc.balance);

        uint newUnlockTime = now + _lockTime;
        require(newUnlockTime >= now);

        acc.balance = newBalance;

        if (newUnlockTime > acc.unlockTime)
        {
            acc.unlockTime = newUnlockTime;
        }

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        nonReentrant
    {
        require(initialized);

        Holder storage acc = Acc[msg.sender];

        // Checks.
        require(_am > 0);
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects: update state before external calls.
        acc.balance -= _am;

        // Interactions: revert if the transfer fails.
        require(msg.sender.call.value(_am)());

        Log.AddMessage(msg.sender, _am, "Collect");
    }

    function()
        public
        payable
    {
        Put(0);
    }
}

contract LogFile
{
    event Message(
        address indexed Sender,
        string Data,
        uint Val,
        uint Time
    );

    function AddMessage(
        address _adr,
        uint _val,
        string _data
    )
        public
    {
        Message(_adr, _data, _val, now);
    }
}