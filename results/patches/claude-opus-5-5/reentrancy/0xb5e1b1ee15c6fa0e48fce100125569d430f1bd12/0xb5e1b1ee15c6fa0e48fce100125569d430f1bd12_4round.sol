pragma solidity ^0.4.19;

contract Private_Bank
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function Private_Bank(address _log) public
    {
        TransferLog = Log(_log);
    }

    function Deposit()
    public
    payable
    nonReentrant
    {
        if(msg.value > MinDeposit)
        {
            balances[msg.sender] += msg.value;
            TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
        }
    }

    function CashOut(uint _am)
    public
    nonReentrant
    {
        require(_am <= balances[msg.sender]);

        // Effects first
        balances[msg.sender] -= _am;

        // Interaction last; revert everything on failure
        require(msg.sender.call.value(_am)());

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function() public payable{}
}

contract Log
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

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log() public
    {
        owner = msg.sender;
    }

    // Allows transferring ownership to the Private_Bank contract after deployment
    function setOwner(address _newOwner) public onlyOwner
    {
        require(_newOwner != address(0));
        owner = _newOwner;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}