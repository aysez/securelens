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
        require(balances[msg.sender] + msg.value >= balances[msg.sender]); // overflow check
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    {
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects before interactions (Checks-Effects-Interactions)
        balances[msg.sender] -= _am;

        // transfer forwards only 2300 gas and reverts on failure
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
        uint    Val;
        uint    Time;
    }

    Message[] public History;

    Message LastMsg;

    address public owner;
    address public bank;

    modifier onlyBank() {
        require(msg.sender == bank);
        _;
    }

    function LogFile() public {
        owner = msg.sender;
    }

    function SetBank(address _bank) public {
        require(msg.sender == owner);
        require(bank == address(0));   // can only be set once
        require(_bank != address(0));
        bank = _bank;
    }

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