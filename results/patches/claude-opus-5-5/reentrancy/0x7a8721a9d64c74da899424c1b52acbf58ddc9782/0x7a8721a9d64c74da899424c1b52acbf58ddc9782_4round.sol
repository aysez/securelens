pragma solidity ^0.4.19;

contract PrivateDeposit
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;
    address public owner;

    Log TransferLog;

    modifier onlyOwner() {
        require(msg.sender == owner);           // was tx.origin
        _;
    }

    function PrivateDeposit() public
    {
        owner = msg.sender;
        TransferLog = new Log();                // logger fixed at deployment; setLog removed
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

        // Effects (state updated BEFORE external interaction)
        balances[msg.sender] -= _am;
        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // Interaction
        msg.sender.transfer(_am);               // reverts everything on failure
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

    Message[] public History;
    Message LastMsg;

    address public depositContract;

    function Log() public
    {
        depositContract = msg.sender;           // the PrivateDeposit that deployed it
    }

    modifier onlyDepositContract() {
        require(msg.sender == depositContract);
        _;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyDepositContract
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}