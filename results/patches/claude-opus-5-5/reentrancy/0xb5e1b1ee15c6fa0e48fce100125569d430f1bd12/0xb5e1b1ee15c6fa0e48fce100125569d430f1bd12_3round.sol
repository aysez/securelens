pragma solidity ^0.4.19;

contract Private_Bank
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log public TransferLog;

    // The bank creates its own Log, so the logger is known and trusted,
    // and only this bank can write to it.
    function Private_Bank() public
    {
        TransferLog = new Log();
    }

    function Deposit()
    public
    payable
    {
        // Reject deposits that are too small instead of silently keeping the Ether
        require(msg.value >= MinDeposit);

        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
    public
    {
        // Checks
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;
        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // Interaction: transfer() forwards only 2300 gas and reverts on failure
        msg.sender.transfer(_am);
    }

    function() public payable {}
}

contract Log
{
    struct Message
    {
        address Sender;
        string  Data;
        uint    Val;
        uint    Time;
    }

    address public owner;

    Message[] public History;

    Message LastMsg;

    function Log() public
    {
        owner = msg.sender;   // the Private_Bank that deployed this Log
    }

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        LastMsg.Sender = _adr;
        LastMsg.Time   = now;
        LastMsg.Val    = _val;
        LastMsg.Data   = _data;
        History.push(LastMsg);
    }
}