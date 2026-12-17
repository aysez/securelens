pragma solidity ^0.4.19;

contract PrivateBank
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log public TransferLog;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function PrivateBank() public
    {
        // Deploy our own trusted logger instead of trusting an arbitrary address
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
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects first (Checks-Effects-Interactions)
        balances[msg.sender] -= _am;

        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // Interaction last; revert everything if the transfer fails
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

    uint public constant MAX_HISTORY = 10000;

    address public owner;

    Message[] public History;

    Message LastMsg;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log() public
    {
        owner = msg.sender; // the PrivateBank that deployed it
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        LastMsg.Sender = _adr;
        LastMsg.Time   = now;
        LastMsg.Val    = _val;
        LastMsg.Data   = _data;

        if (History.length < MAX_HISTORY) {
            History.push(LastMsg);
        }
    }

    function HistoryLength() public view returns (uint)
    {
        return History.length;
    }
}