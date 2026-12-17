pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping (address => uint) public balances;

    Log public TransferLog;

    uint public MinDeposit = 1 ether;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function ETH_VAULT()
    public
    {
        // Deploy our own trusted Log; the vault becomes its owner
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

        // Interaction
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

    address public owner;

    Message[] public History;

    Message LastMsg;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log() public {
        owner = msg.sender;   // the ETH_VAULT that deploys it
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