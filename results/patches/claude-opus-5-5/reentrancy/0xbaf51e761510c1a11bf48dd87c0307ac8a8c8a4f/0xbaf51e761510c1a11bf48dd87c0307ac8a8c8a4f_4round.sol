pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log public TransferLog;

    function ETH_VAULT()
    public
    {
        // The vault deploys its own Log contract, so only this vault can write to it.
        // An arbitrary external _log address is no longer accepted.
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
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects: update state BEFORE the external call (Checks-Effects-Interactions)
        balances[msg.sender] -= _am;
        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // Interaction: transfer() forwards only 2300 gas and reverts on failure,
        // so the whole transaction (including the balance update) is undone if it fails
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

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    function Log()
    public
    {
        // The deploying ETH_VAULT becomes the only authorized writer
        owner = msg.sender;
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