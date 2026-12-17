pragma solidity ^0.4.19;

contract PrivateDeposit
{
    mapping(address => uint) public balances;

    uint public MinDeposit = 1 ether;
    address public owner;

    Log TransferLog;

    bool private locked = false;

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

    function PrivateDeposit() public
    {
        owner = msg.sender;
        TransferLog = new Log();
    }

    function setLog(address _lib) public onlyOwner
    {
        TransferLog = Log(_lib);
    }

    function Deposit() public payable
    {
        if (msg.value >= MinDeposit)
        {
            balances[msg.sender] += msg.value;
            TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
        }
    }

    function CashOut(uint _am) public nonReentrant
    {
        if (_am <= balances[msg.sender])
        {
            // Update the balance before transferring Ether.
            balances[msg.sender] -= _am;

            if (msg.sender.call.value(_am)())
            {
                TransferLog.AddMessage(msg.sender, _am, "CashOut");
            }
            else
            {
                // Restore the balance if the transfer fails.
                balances[msg.sender] += _am;
            }
        }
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

    Message[] public History;

    Message LastMsg;

    function AddMessage(address _adr, uint _val, string _data) public
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}