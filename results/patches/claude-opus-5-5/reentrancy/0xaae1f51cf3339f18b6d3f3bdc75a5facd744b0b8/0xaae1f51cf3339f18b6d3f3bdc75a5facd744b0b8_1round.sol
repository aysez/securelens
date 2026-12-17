pragma solidity ^0.4.19;

contract DEP_BANK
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

    // Constructor (pre-0.4.22 syntax)
    function DEP_BANK() public {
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
        intitalized = true;
    }

    function Deposit()
    public
    payable
    {
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    {
        // Checks
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        // Interactions
        require(msg.sender.call.value(_am)());

        Log.AddMessage(msg.sender, _am, "Collect");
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

    function LogFile() public {
        owner = msg.sender;
    }

    // Owner authorizes the bank contract as the only writer
    function SetWriter(address _writer) public {
        require(msg.sender == owner);
        writer = _writer;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        require(msg.sender == writer);
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}