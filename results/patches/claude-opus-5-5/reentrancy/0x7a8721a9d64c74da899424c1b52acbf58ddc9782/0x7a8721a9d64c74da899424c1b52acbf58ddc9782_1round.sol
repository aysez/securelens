pragma solidity ^0.4.19;

contract PrivateDeposit
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;
    address public owner;

    Log TransferLog;

    bool private locked;

    modifier onlyOwner() {
        // FIX: use msg.sender instead of tx.origin (phishing-resistant auth)
        require(msg.sender == owner);
        _;
    }

    // FIX: reentrancy guard (defence in depth, also blocks cross-function reentrancy)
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

    function setLog(address _lib) public onlyOwner
    {
        require(_lib != address(0));
        TransferLog = Log(_lib);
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

        // FIX: Checks-Effects-Interactions — update state BEFORE the external call
        balances[msg.sender] -= _am;
        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // FIX: use transfer (2300 gas stipend, reverts on failure)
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

    // FIX: only the deploying contract (PrivateDeposit) may write to the log
    address public writer;

    function Log() public
    {
        writer = msg.sender;
    }

    modifier onlyWriter() {
        require(msg.sender == writer);
        _;
    }

    function AddMessage(address _adr, uint _val, string _data)
        public
        onlyWriter
    {
        LastMsg.Sender = _adr;
        LastMsg.Time   = now;
        LastMsg.Val    = _val;
        LastMsg.Data   = _data;
        History.push(LastMsg);
    }
}