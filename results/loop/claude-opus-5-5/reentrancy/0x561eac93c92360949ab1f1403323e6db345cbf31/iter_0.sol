pragma solidity ^0.4.19;

contract BANK_SAFE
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

    function BANK_SAFE() public {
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
        require(balances[msg.sender] + msg.value >= balances[msg.sender]); // overflow check
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    {
        require(balances[msg.sender] >= MinSum && balances[msg.sender] >= _am);

        // Effects: lower the balance BEFORE the external call
        balances[msg.sender] -= _am;

        Log.AddMessage(msg.sender, _am, "Collect");

        // Interaction: send the ether last; undo everything if it fails
        require(msg.sender.call.value(_am)());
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

    Message[] public History;

    Message LastMsg;

    address public owner;
    address public writer;   // the only contract allowed to add log entries

    function LogFile() public {
        owner = msg.sender;
    }

    // Can be set only once, by the owner, to the BANK_SAFE address
    function SetWriter(address _writer) public {
        require(msg.sender == owner);
        require(writer == address(0));
        require(_writer != address(0));
        writer = _writer;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        require(msg.sender == writer);   // outside users can't grow History
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}