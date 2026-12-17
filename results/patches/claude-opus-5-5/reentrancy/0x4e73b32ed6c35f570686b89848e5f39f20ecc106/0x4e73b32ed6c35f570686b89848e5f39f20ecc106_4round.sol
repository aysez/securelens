pragma solidity ^0.4.19;

contract PRIVATE_ETH_CELL
{
    mapping (address => uint256) public balances;

    uint public MinSum;

    LogFile Log;

    bool intitalized;

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function PRIVATE_ETH_CELL() public {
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
    {
        require(intitalized);
        require(msg.value > 0);
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    {
        require(intitalized);
        require(_am > 0);
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        Log.AddMessage(msg.sender, _am, "Collect");

        // Interaction: transfer forwards only 2300 gas and reverts on failure
        msg.sender.transfer(_am);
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
        uint Val;
        uint  Time;
    }

    uint constant public MAX_HISTORY = 100;

    // Fixed-size ring buffer: the array length can never be grown by users
    Message[100] public History;
    uint public historyIndex;
    uint public totalMessages;

    Message public LastMsg;

    address public owner;
    mapping (address => bool) public writers;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier onlyWriter() {
        require(writers[msg.sender]);
        _;
    }

    function LogFile() public {
        owner = msg.sender;
    }

    function SetWriter(address _writer, bool _allowed)
    public
    onlyOwner
    {
        writers[_writer] = _allowed;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyWriter
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;

        History[historyIndex] = LastMsg;
        historyIndex = (historyIndex + 1) % MAX_HISTORY;
        totalMessages++;
    }
}