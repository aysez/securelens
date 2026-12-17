pragma solidity ^0.4.19;

contract Log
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

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log() public {
        owner = msg.sender;   // the PrivateBank that deploys this log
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

contract PrivateBank
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log public TransferLog;

    function PrivateBank() public
    {
        // Deploy a trusted Log instead of accepting an arbitrary address
        TransferLog = new Log();
    }

    function Deposit()
    public
    payable
    {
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

        // Effects (state updated BEFORE the external call)
        balances[msg.sender] -= _am;
        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // Interaction (limited gas, reverts on failure)
        msg.sender.transfer(_am);
    }

    function() public payable
    {
        revert();   // force users to go through Deposit()
    }
}