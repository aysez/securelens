pragma solidity ^0.4.19;

contract PERSONAL_BANK
{
    mapping(address => uint256) public balances;

    uint256 public MinSum = 1 ether;
    address public owner;

    LogFile public Log;

    bool public initialized;
    bool private locked;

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

    function PERSONAL_BANK() public
    {
        owner = msg.sender;
        Log = new LogFile();
    }

    function SetMinSum(uint256 _val)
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
        Log = LogFile(_log);
    }

    function Initialized()
        public
        onlyOwner
    {
        initialized = true;
    }

    function Deposit()
        public
        payable
    {
        balances[msg.sender] += msg.value;

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint256 _am)
        public
        payable
        nonReentrant
    {
        if (balances[msg.sender] >= MinSum &&
            balances[msg.sender] >= _am)
        {
            // Update accounting before transferring Ether.
            balances[msg.sender] -= _am;

            if (msg.sender.call.value(_am)())
            {
                Log.AddMessage(msg.sender, _am, "Collect");
            }
            else
            {
                // Restore the balance if the transfer fails.
                balances[msg.sender] += _am;
            }
        }
    }

    function()
        public
        payable
    {
        Deposit();
    }
}

contract LogFile
{
    address public bank;

    event Message(
        address indexed Sender,
        uint256 Val,
        string Data,
        uint256 Time
    );

    function LogFile() public
    {
        bank = msg.sender;
    }

    function AddMessage(
        address _adr,
        uint256 _val,
        string _data
    )
        public
    {
        Message(_adr, _val, _data, now);
    }
}