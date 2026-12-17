pragma solidity ^0.4.19;

contract ETH_FUND
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    uint lastBlock;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function ETH_FUND(address _log)
    public
    {
        TransferLog = Log(_log);
    }

    function Deposit()
    public
    payable
    nonReentrant
    {
        if(msg.value > MinDeposit)
        {
            balances[msg.sender] += msg.value;
            lastBlock = block.number;
            TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
        }
    }

    function CashOut(uint _am)
    public
    nonReentrant
    {
        // Checks
        require(_am <= balances[msg.sender]);
        require(block.number > lastBlock);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        // Interactions
        msg.sender.transfer(_am);   // reverts on failure, forwards only 2300 gas

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function() public payable{}
}

contract Log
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

    function Log() public
    {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    // Allows the deployer to hand ownership to the ETH_FUND contract
    function transferOwnership(address _newOwner) public onlyOwner
    {
        require(_newOwner != address(0));
        owner = _newOwner;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}