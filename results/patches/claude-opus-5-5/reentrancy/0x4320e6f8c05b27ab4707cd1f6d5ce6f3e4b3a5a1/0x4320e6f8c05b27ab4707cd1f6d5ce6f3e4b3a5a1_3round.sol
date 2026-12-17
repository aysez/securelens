pragma solidity ^0.4.19;

contract ACCURAL_DEPOSIT
{
    mapping (address => uint256) public balances;

    uint public MinSum = 1 ether;

    LogFile Log;

    address public owner;

    bool public intitalized;

    // Simple reentrancy lock
    bool private locked;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier notInitialized() {
        require(!intitalized);
        _;
    }

    modifier noReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function ACCURAL_DEPOSIT() public {
        owner = msg.sender;
    }

    function SetMinSum(uint _val)
        public
        onlyOwner
        notInitialized
    {
        MinSum = _val;
    }

    function SetLogFile(address _log)
        public
        onlyOwner
        notInitialized
    {
        require(_log != address(0));
        Log = LogFile(_log);
    }

    function Initialized()
        public
        onlyOwner
        notInitialized
    {
        require(address(Log) != address(0));
        intitalized = true;
    }

    function Deposit()
        public
        payable
        noReentrant
    {
        require(intitalized);
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        noReentrant
    {
        require(intitalized);
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        Log.AddMessage(msg.sender, _am, "Collect");

        // Interaction: transfer() forwards only 2300 gas and reverts on failure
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

    function LogFile() public {
        owner = msg.sender;
    }

    // Owner authorizes the deposit contract as the only writer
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