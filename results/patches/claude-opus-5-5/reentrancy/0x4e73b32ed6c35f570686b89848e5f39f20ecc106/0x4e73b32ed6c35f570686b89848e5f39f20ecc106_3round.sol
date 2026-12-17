pragma solidity ^0.4.19;

contract PRIVATE_ETH_CELL
{
    mapping (address => uint256) public balances;

    uint public MinSum;

    LogFile Log;

    bool intitalized;

    address public owner;

    bool private locked;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    // Constructor (pre-0.4.22 syntax)
    function PRIVATE_ETH_CELL()
    public
    {
        owner = msg.sender;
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
        Log = LogFile(_log);
    }

    function Initialized()
    public
    onlyOwner
    {
        require(address(Log) != address(0));
        intitalized = true;
    }

    function Deposit()
    public
    payable
    nonReentrant
    {
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        // Checks
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects (state updated BEFORE the external call)
        balances[msg.sender] -= _am;

        // Interactions
        if (msg.sender.call.value(_am)())
        {
            Log.AddMessage(msg.sender, _am, "Collect");
        }
        else
        {
            // Revert the effect if the transfer failed
            balances[msg.sender] += _am;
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
    address public writer;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier onlyWriter() {
        require(msg.sender == writer);
        _;
    }

    function LogFile()
    public
    {
        owner = msg.sender;
    }

    // Owner sets the PRIVATE_ETH_CELL contract address as the only allowed writer
    function SetWriter(address _writer)
    public
    onlyOwner
    {
        require(_writer != address(0));
        writer = _writer;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyWriter
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}