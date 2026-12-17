pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping (address => uint) public balances;

    Log public TransferLog;

    uint public MinDeposit = 1 ether;

    // Reentrancy guard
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
        // The vault deploys its own Log, so the Log's owner is this vault.
        // This also prevents a malicious, pre-deployed Log contract from being injected.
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

        // Checks-Effects-Interactions: update state BEFORE the external call
        balances[msg.sender] -= _am;

        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // transfer() forwards only 2300 gas and reverts on failure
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

    Message[] public History;

    Message LastMsg;

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log()
    public
    {
        owner = msg.sender; // the ETH_VAULT that deploys it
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

    function HistoryLength()
    public
    view
    returns (uint)
    {
        return History.length;
    }
}