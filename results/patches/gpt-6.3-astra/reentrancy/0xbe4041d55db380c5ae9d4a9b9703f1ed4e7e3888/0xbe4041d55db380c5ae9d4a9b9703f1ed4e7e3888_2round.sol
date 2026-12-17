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

    bool private intitalized;
    bool private locked;
    address private owner;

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
        require(acc.balance + msg.value >= acc.balance);
        require(now + _lockTime >= now);

        acc.balance += msg.value;

        uint newUnlockTime = now + _lockTime;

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

        // Checks
        require(_am > 0);
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects
        acc.balance -= _am;

        // Interactions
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
    // Replace unbounded storage array with event-based logging.
    event Message(
        address indexed Sender,
        string Data,
        uint Val,
        uint Time
    );

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        Message(_adr, _data, _val, now);
    }
}