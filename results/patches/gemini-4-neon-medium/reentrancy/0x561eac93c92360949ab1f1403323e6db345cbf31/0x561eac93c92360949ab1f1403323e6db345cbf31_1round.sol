pragma solidity ^0.4.19;

contract BANK_SAFE
{
    mapping (address => uint256) public balances;

    uint public MinSum;

    LogFile Log;

    bool private initialized;
    bool private locked;

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function SetMinSum(uint _val)
        public
    {
        require(!initialized);
        MinSum = _val;
    }

    function SetLogFile(address _log)
        public
    {
        require(!initialized);
        Log = LogFile(_log);
    }

    function Initialized()
        public
    {
        initialized = true;
    }

    function Deposit()
        public
        payable
        nonReentrant
    {
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        nonReentrant
    {
        require(balances[msg.sender] >= MinSum && balances[msg.sender] >= _am);

        balances[msg.sender] -= _am;
        msg.sender.transfer(_am);
        Log.AddMessage(msg.sender, _am, "Collect");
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
    uint public historyCount;

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        History[historyCount] = Message({
            Sender: _adr,
            Data: _data,
            Val: _val,
            Time: now
        });
        historyCount++;
    }
}