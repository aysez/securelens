pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping (address => uint) public balances;

    Log TransferLog;

    uint public MinDeposit = 1 ether;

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
        TransferLog = Log(_log);
    }

    function Deposit()
    public
    payable
    noReentrant
    {
        require(msg.value > MinDeposit);
        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
    public
    noReentrant
    {
        require(_am <= balances[msg.sender]);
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
        string Data;
        uint Val;
        uint Time;
    }

    mapping (uint => Message) public History;
    uint public HistoryLength;

    event MessageAdded(address indexed Sender, uint Val, string Data, uint Time);

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        History[HistoryLength] = Message({
            Sender: _adr,
            Data: _data,
            Val: _val,
            Time: now
        });
        HistoryLength++;
        MessageAdded(_adr, _val, _data, now);
    }
}