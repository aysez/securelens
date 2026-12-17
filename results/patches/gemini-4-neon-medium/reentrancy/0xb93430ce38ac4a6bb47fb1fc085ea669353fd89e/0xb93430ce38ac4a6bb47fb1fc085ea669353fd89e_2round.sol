pragma solidity ^0.4.19;

contract PrivateBank
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    function PrivateBank(address _lib)
        public
    {
        TransferLog = Log(_lib);
    }

    function Deposit()
        public
        payable
    {
        if (msg.value >= MinDeposit)
        {
            require(balances[msg.sender] + msg.value >= balances[msg.sender]);
            balances[msg.sender] += msg.value;
            TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
        }
    }

    function CashOut(uint _am)
        public
    {
        if (_am <= balances[msg.sender])
        {
            balances[msg.sender] -= _am;
            msg.sender.transfer(_am);
            TransferLog.AddMessage(msg.sender, _am, "CashOut");
        }
    }

    function() public payable {}
}

contract Log
{
    struct Message
    {
        address Sender;
        string  Data;
        uint Val;
        uint Time;
    }

    mapping (uint => Message) public History;
    uint public HistoryCount;

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        History[HistoryCount] = Message({
            Sender: _adr,
            Data: _data,
            Val: _val,
            Time: now
        });
        HistoryCount++;
    }
}