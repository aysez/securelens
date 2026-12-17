pragma solidity ^0.4.19;

contract MONEY_BOX
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping(address => Holder) public Acc;

    uint public MinSum;

    Log LogFile;

    address public owner;
    bool private intitalized;
    bool private locked;

    function MONEY_BOX() public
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
        require(!intitalized);
        MinSum = _val;
    }

    function SetLogFile(address _log)
        public
        onlyOwner
    {
        require(!intitalized);
        require(_log != address(0));
        LogFile = Log(_log);
    }

    function Initialized()
        public
        onlyOwner
    {
        require(!intitalized);
        require(address(LogFile) != address(0));
        intitalized = true;
    }

    function Put(uint _lockTime)
        public
        payable
        nonReentrant
    {
        require(intitalized);

        Holder storage acc = Acc[msg.sender];

        // Prevent arithmetic overflow.
        uint newBalance = acc.balance + msg.value;
        require(newBalance >= acc.balance);

        uint newUnlockTime = now + _lockTime;
        require(newUnlockTime >= now);

        // Update state before external calls.
        acc.balance = newBalance;

        if (newUnlockTime > acc.unlockTime)
        {
            acc.unlockTime = newUnlockTime;
        }

        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        nonReentrant
    {
        require(intitalized);

        Holder storage acc = Acc[msg.sender];

        // Checks.
        require(_am > 0);
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects.
        acc.balance -= _am;

        // Interactions.
        // A failed transfer reverts the balance deduction.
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
    // Events avoid unbounded storage array growth.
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