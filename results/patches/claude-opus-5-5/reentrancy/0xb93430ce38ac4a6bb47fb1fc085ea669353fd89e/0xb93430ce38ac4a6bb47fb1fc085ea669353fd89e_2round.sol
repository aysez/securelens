pragma solidity ^0.4.19;

contract PrivateBank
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

    function PrivateBank() public
    {
        // Deploy a trusted logger instead of trusting an arbitrary address
        TransferLog = new Log();
    }

    function Deposit()
    public
    payable
    nonReentrant
    {
        require(msg.value >= MinDeposit);
        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
    public
    nonReentrant
    {
        // Checks
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects (update state BEFORE the external call)
        balances[msg.sender] -= _am;
        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // Interaction (revert everything if the transfer fails)
        require(msg.sender.call.value(_am)());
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

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log() public
    {
        owner = msg.sender; // the PrivateBank that deployed this Log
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