pragma solidity ^0.4.19;

contract ACCURAL_DEPOSIT
{
    mapping (address => uint256) public balances;

    uint public MinSum = 1 ether;

    LogFile Log = LogFile(0x0486cF65A2F2F3A392CBEa398AFB7F5f0B72FF46);

    bool intitalized;

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function ACCURAL_DEPOSIT() public {
        owner = msg.sender;
    }

    function SetMinSum(uint _val)
    public
    onlyOwner
    {
        require(!intitalized);
        MinSum = _val;
    }

    function SetLogFile(address _log)
    public
    onlyOwner
    {
        require(!intitalized);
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
    {
        require(msg.value > 0);
        require(balances[msg.sender] + msg.value >= balances[msg.sender]); // overflow check
        balances[msg.sender] += msg.value;
        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    {
        // Checks
        require(_am > 0);
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        // Interaction: revert everything if the transfer fails
        require(msg.sender.call.value(_am)());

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
    // Events instead of an unbounded storage array
    event Message(address indexed Sender, string Data, uint Val, uint Time);

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        emit Message(_adr, _data, _val, now);
    }
}