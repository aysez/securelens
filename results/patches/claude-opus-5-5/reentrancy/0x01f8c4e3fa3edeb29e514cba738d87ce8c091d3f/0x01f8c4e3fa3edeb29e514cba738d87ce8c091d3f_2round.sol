pragma solidity ^0.4.19;

contract PERSONAL_BANK
{
    mapping (address => uint256) public balances;

    uint public MinSum = 1 ether;

    LogFile Log;

    bool intitalized;

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function PERSONAL_BANK(address _log) public {
        owner = msg.sender;
        Log = LogFile(_log);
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
        require(msg.value > 0);
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    {
        // Checks
        require(_am > 0);
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        // Interactions
        // transfer() forwards only 2300 gas and reverts on failure,
        // so the whole transaction (including the balance update) rolls back.
        msg.sender.transfer(_am);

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
        uint Val;
        uint  Time;
    }

    Message[] public History;

    Message LastMsg;

    address public owner;
    address public bank;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier onlyBank() {
        require(msg.sender == bank);
        _;
    }

    function LogFile() public {
        owner = msg.sender;
    }

    function SetBank(address _bank)
    public
    onlyOwner
    {
        require(_bank != address(0));
        bank = _bank;
    }

    // Only the authorized bank contract can append to History,
    // preventing arbitrary users from growing the array.
    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyBank
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}