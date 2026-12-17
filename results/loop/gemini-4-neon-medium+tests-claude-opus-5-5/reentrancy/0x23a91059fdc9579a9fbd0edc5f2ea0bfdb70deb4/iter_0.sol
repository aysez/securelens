pragma solidity ^0.4.19;

contract PrivateBank
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    bool private locked;

    modifier noReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function PrivateBank(address _log) public
    {
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit()
        public
        payable
        noReentrant
    {
        if (msg.value >= MinDeposit)
        {
            require(balances[msg.sender] + msg.value >= balances[msg.sender]);
            balances[msg.sender] += msg.value;
            TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
        }
    }

    function CashOut(uint _am)
        public
        noReentrant
    {
        require(_am <= balances[msg.sender]);

        // Effects before interactions (Checks-Effects-Interactions pattern)
        balances[msg.sender] -= _am;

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
        string Data;
        uint Val;
        uint Time;
    }

    Message[] public History;

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log() public
    {
        owner = msg.sender;
    }

    function setOwner(address _newOwner) public onlyOwner
    {
        require(_newOwner != address(0));
        owner = _newOwner;
    }

    function AddMessage(address _adr, uint _val, string _data)
        public
        onlyOwner
    {
        Message memory newMsg = Message(_adr, _data, _val, now);
        History.push(newMsg);
    }
}