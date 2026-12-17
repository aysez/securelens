pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    function ETH_VAULT()
    public
    {
        // Deploy our own trusted Log; this vault becomes its only authorized writer
        TransferLog = new Log();
    }

    function Deposit()
    public
    payable
    {
        require(msg.value > MinDeposit);
        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
    public
    {
        require(_am <= balances[msg.sender]);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        // Interactions: transfer() forwards only 2300 gas and reverts on failure
        msg.sender.transfer(_am);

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

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    function Log()
    public
    {
        owner = msg.sender; // the ETH_VAULT that deployed it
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