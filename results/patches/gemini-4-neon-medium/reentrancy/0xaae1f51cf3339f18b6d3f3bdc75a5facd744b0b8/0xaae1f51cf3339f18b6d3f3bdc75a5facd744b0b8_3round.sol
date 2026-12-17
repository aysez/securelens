pragma solidity ^0.4.19;

contract DEP_BANK
{
    mapping (address => uint256) public balances;

    uint public MinSum;

    LogFile Log;

    bool intitalized;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function SetMinSum(uint _val)
    public
    {
        require(!intitalized);
        MinSum = _val;
    }

    function SetLogFile(address _log)
    public
    {
        require(!intitalized);
        Log = LogFile(_log);
    }

    function Initialized()
    public
    {
        intitalized = true;
    }

    function Deposit()
    public
    payable
    nonReentrant
    {
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        if (balances[msg.sender] >= MinSum && balances[msg.sender] >= _am)
        {
            balances[msg.sender] -= _am;
            Log.AddMessage(msg.sender, _am, "Collect");
            msg.sender.transfer(_am);
        }
    }

    function()
    public
    payable
    {
        Deposit();
    }
}

contract LogFile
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

    event MessageAdded(address indexed Sender, uint Val, string Data, uint Time);

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        Message memory lastMsg = Message({
            Sender: _adr,
            Data: _data,
            Val: _val,
            Time: now
        });
        History[HistoryCount] = lastMsg;
        HistoryCount += 1;
        MessageAdded(_adr, _val, _data, now);
    }
}