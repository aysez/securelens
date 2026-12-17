pragma solidity ^0.4.19;

contract PERSONAL_BANK
{
    mapping (address => uint256) public balances;

    uint public MinSum = 1 ether;

    LogFile Log = LogFile(0x0486cF65A2F2F3A392CBEa398AFB7F5f0B72FF46);

    bool intitalized;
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
        if (intitalized) revert();
        MinSum = _val;
    }

    function SetLogFile(address _log)
    public
    {
        if (intitalized) revert();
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
            require(msg.sender.call.value(_am)());
            Log.AddMessage(msg.sender, _am, "Collect");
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

    address public owner;
    Message[] public History;

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    function LogFile()
    public
    {
        owner = msg.sender;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        Message memory newMsg;
        newMsg.Sender = _adr;
        newMsg.Time = now;
        newMsg.Val = _val;
        newMsg.Data = _data;
        History.push(newMsg);
    }
}