pragma solidity ^0.4.19;

contract ACCURAL_DEPOSIT
{
    mapping(address => uint256) public balances;

    uint256 public MinSum = 1 ether;

    LogFile public Log;
    address public owner;

    bool public initialized;
    bool private locked;

    function ACCURAL_DEPOSIT() public
    {
        owner = msg.sender;
        Log = new LogFile();
    }

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function SetMinSum(uint256 _val) public
    {
        if (initialized) revert();
        MinSum = _val;
    }

    function SetLogFile(address _log) public
    {
        if (initialized) revert();
        Log = LogFile(_log);
    }

    function Initialized() public
    {
        initialized = true;
    }

    function Deposit() public payable
    {
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint256 _am) public payable nonReentrant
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

    function() public payable
    {
        Deposit();
    }
}

contract LogFile
{
    address public authorizedContract;

    struct LogEntry
    {
        address Sender;
        string Data;
        uint256 Val;
        uint256 Time;
    }

    LogEntry[] public History;

    event Message(
        address indexed Sender,
        uint256 Val,
        string Data,
        uint256 Time
    );

    function LogFile() public
    {
        authorizedContract = msg.sender;
    }

    function AddMessage(
        address _adr,
        uint256 _val,
        string _data
    )
        public
    {
        History.push(LogEntry(_adr, _data, _val, now));
        Message(_adr, _val, _data, now);
    }
}