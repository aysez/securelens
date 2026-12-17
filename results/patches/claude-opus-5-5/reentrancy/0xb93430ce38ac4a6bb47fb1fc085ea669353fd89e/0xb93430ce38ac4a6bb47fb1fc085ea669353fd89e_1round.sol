pragma solidity ^0.4.19;

contract PrivateBank
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    function PrivateBank() public
    {
        // Deploy our own trusted Log instance; this contract becomes its owner
        TransferLog = new Log();
    }

    function Deposit()
    public
    payable
    {
        require(msg.value >= MinDeposit);
        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
    public
    {
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        TransferLog.AddMessage(msg.sender, _am, "CashOut");

        // Interaction: transfer forwards only 2300 gas and reverts on failure
        msg.sender.transfer(_am);
    }

    function() public payable {}
}

contract Log
{
    address public owner;

    event Message(address indexed Sender, string Data, uint Val, uint Time);

    modifier onlyOwner()
    {
        require(msg.sender == owner);
        _;
    }

    function Log() public
    {
        owner = msg.sender;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        // Emit an event instead of pushing to an unbounded storage array
        Message(_adr, _data, _val, now);
    }
}