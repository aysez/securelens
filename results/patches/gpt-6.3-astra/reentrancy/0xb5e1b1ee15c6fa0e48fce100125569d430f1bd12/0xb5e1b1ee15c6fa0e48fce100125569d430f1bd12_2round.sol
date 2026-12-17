pragma solidity ^0.4.19;

contract Private_Bank
{
    mapping(address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    bool private locked;

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function Private_Bank(address _log) public
    {
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit() public payable nonReentrant
    {
        require(msg.value > MinDeposit);

        uint newBalance = balances[msg.sender] + msg.value;
        require(newBalance >= balances[msg.sender]);

        balances[msg.sender] = newBalance;

        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am) public nonReentrant
    {
        // Checks
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects
        balances[msg.sender] -= _am;

        // Interactions
        require(msg.sender.call.value(_am)());

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function() public payable
    {
        Deposit();
    }
}

contract Log
{
    event Message(
        address indexed Sender,
        uint Val,
        string Data,
        uint Time
    );

    function AddMessage(
        address _adr,
        uint _val,
        string _data
    )
        public
    {
        Message(_adr, _val, _data, now);
    }
}