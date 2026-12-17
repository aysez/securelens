pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    bool private locked;

    modifier noReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function ETH_VAULT(address _log)
    public
    {
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit()
    public
    payable
    noReentrant
    {
        require(msg.value > MinDeposit);
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);
        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
    public
    noReentrant
    {
        require(_am <= balances[msg.sender]);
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

    mapping (uint => Message) public History;
    uint public HistoryCount;

    address public owner;
    mapping (address => bool) public authorized;

    event MessageAdded(address indexed Sender, uint Val, string Data, uint Time);

    modifier onlyAuthorized()
    {
        require(msg.sender == owner || authorized[msg.sender]);
        _;
    }

    function Log()
    public
    {
        owner = msg.sender;
    }

    function setAuthorized(address _addr, bool _status)
    public
    {
        require(msg.sender == owner);
        authorized[_addr] = _status;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyAuthorized
    {
        History[HistoryCount] = Message(_adr, _data, _val, now);
        HistoryCount += 1;
        MessageAdded(_adr, _val, _data, now);
    }
}