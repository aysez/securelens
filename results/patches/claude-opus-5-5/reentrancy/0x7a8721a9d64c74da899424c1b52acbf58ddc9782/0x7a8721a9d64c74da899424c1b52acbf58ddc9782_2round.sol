pragma solidity ^0.4.19;

contract PrivateDeposit
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;
    address public owner;

    Log TransferLog;

    modifier onlyOwner() {
        require(msg.sender == owner);          // use msg.sender, not tx.origin
        _;
    }

    function PrivateDeposit() public
    {
        owner = msg.sender;
        TransferLog = new Log();               // this contract is the Log's owner
    }

    // setLog removed: swapping the log for an arbitrary contract could be used
    // to block withdrawals (honeypot) or to re-enter this contract.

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

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;
        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // Interaction: transfer forwards only 2300 gas and reverts on failure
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
        uint Val;
        uint  Time;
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
        owner = msg.sender;                    // the PrivateDeposit contract
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner                                  // only the bank can append entries
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}