pragma solidity ^0.4.19;

contract PrivateDeposit
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;
    address public owner;
    bool private locked;

    Log TransferLog;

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

    function PrivateDeposit() public
    {
        owner = msg.sender;
        TransferLog = new Log();
    }

    function setLog(address _lib) public onlyOwner
    {
        require(_lib != address(0));
        TransferLog = Log(_lib);
    }

    function Deposit()
    public
    payable
    nonReentrant
    {
        require(msg.value >= MinDeposit);
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);
        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
    public
    nonReentrant
    {
        require(_am <= balances[msg.sender]);
        balances[msg.sender] -= _am;
        msg.sender.transfer(_am);
        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function() public payable {}
}

contract Log
{
    address public owner;

    struct Message
    {
        address Sender;
        string  Data;
        uint Val;
        uint Time;
    }

    Message public LastMsg;

    event MessageAdded(address indexed Sender, string Data, uint Val, uint Time);

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log() public
    {
        owner = msg.sender;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        MessageAdded(_adr, _data, _val, now);
    }
}