pragma solidity ^0.4.19;

contract PERSONAL_BANK
{
    mapping (address=>uint256) public balances;

    uint public MinSum = 1 ether;

    LogFile Log = LogFile(0x0486cF65A2F2F3A392CBEa398AFB7F5f0B72FF46);

    bool intitalized;

    address public owner;

    bool private locked;

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function PERSONAL_BANK()
    public
    {
        owner = msg.sender;
    }

    function SetMinSum(uint _val)
    public
    onlyOwner
    {
        if(intitalized) revert();
        MinSum = _val;
    }

    function SetLogFile(address _log)
    public
    onlyOwner
    {
        if(intitalized) revert();
        Log = LogFile(_log);
    }

    function Initialized()
    public
    onlyOwner
    {
        intitalized = true;
    }

    function Deposit()
    public
    payable
    {
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        // Checks
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects (state updated BEFORE the external call)
        balances[msg.sender] -= _am;

        // Interaction
        if (!msg.sender.call.value(_am)())
        {
            // Restore the balance if the transfer failed
            balances[msg.sender] += _am;
            revert();
        }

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
        string  Data;
        uint Val;
        uint  Time;
    }

    Message[] public History;

    Message LastMsg;

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}