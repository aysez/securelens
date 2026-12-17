pragma solidity ^0.4.19;

contract Private_Bank
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    function Private_Bank(address _log)
    public
    {
        TransferLog = Log(_log);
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
        require(_am <= balances[msg.sender]);

        // Effects before interactions (prevents reentrancy)
        balances[msg.sender] -= _am;

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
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
        uint Time;
    }

    Message[] public History;

    address public owner;
    address public bank;

    function Log() public
    {
        owner = msg.sender;
    }

    modifier onlyAuthorized()
    {
        require(msg.sender == owner || msg.sender == bank);
        _;
    }

    function setBank(address _bank)
    public
    {
        require(msg.sender == owner);
        bank = _bank;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyAuthorized
    {
        Message memory newMsg = Message(_adr, _data, _val, now);
        History.push(newMsg);
    }
}