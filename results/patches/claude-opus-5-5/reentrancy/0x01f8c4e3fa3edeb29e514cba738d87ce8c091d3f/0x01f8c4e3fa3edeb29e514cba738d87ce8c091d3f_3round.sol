pragma solidity ^0.4.19;

contract PERSONAL_BANK
{
    mapping (address => uint256) public balances;

    uint public MinSum = 1 ether;

    LogFile Log = LogFile(0x0486cF65A2F2F3A392CBEa398AFB7F5f0B72FF46);

    bool intitalized;

    address public owner;

    bool private locked;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier notInitialized() {
        require(!intitalized);
        _;
    }

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function PERSONAL_BANK() public {
        owner = msg.sender;
    }

    function SetMinSum(uint _val)
    public
    onlyOwner
    notInitialized
    {
        MinSum = _val;
    }

    function SetLogFile(address _log)
    public
    onlyOwner
    notInitialized
    {
        require(_log != address(0));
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
    nonReentrant
    {
        _deposit();
    }

    function _deposit()
    internal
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

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        // Interactions: send Ether; transfer() reverts on failure
        msg.sender.transfer(_am);

        Log.AddMessage(msg.sender, _am, "Collect");
    }

    function()
    public
    payable
    nonReentrant
    {
        _deposit();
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

    address public owner;

    mapping (address => bool) public authorized;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier onlyAuthorized() {
        require(authorized[msg.sender]);
        _;
    }

    function LogFile() public {
        owner = msg.sender;
    }

    function setAuthorized(address _writer, bool _status)
    public
    onlyOwner
    {
        require(_writer != address(0));
        authorized[_writer] = _status;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyAuthorized
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}