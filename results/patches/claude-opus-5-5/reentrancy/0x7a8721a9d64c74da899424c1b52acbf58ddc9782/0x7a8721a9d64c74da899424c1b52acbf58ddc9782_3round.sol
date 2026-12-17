pragma solidity ^0.4.19;

contract PrivateDeposit
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;
    address public owner;

    Log TransferLog;

    bool private locked;

    modifier onlyOwner() {
        require(msg.sender == owner);          // use msg.sender, not tx.origin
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

    // setLog removed: allowing the owner to replace the logger with an
    // arbitrary contract lets them block withdrawals (honeypot pattern).

    function Deposit()
    public
    payable
    {
        if(msg.value >= MinDeposit)
        {
            balances[msg.sender] += msg.value;
            TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
        }
    }

    function CashOut(uint _am)
    public
    nonReentrant
    {
        // Checks
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects (state updated BEFORE the external call)
        balances[msg.sender] -= _am;

        // Interactions
        require(msg.sender.call.value(_am)());

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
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
        owner = msg.sender;   // the PrivateDeposit contract that deployed it
    }

    // Only the owning contract can append, so arbitrary users
    // cannot grow the History array.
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