pragma solidity ^0.4.19;

contract ETH_FUND
{
    mapping(address => uint) public balances;
    mapping(address => uint) public lastBlock;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    bool private locked = false;

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function ETH_FUND(address _log)
        public
    {
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit()
        public
        payable
        nonReentrant
    {
        require(msg.value > MinDeposit);

        uint newBalance = balances[msg.sender] + msg.value;
        require(newBalance >= balances[msg.sender]);

        balances[msg.sender] = newBalance;
        lastBlock[msg.sender] = block.number;

        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
        public
        nonReentrant
    {
        // Checks
        require(_am > 0);
        require(_am <= balances[msg.sender]);
        require(block.number > lastBlock[msg.sender]);

        // Effects
        balances[msg.sender] -= _am;

        // Interactions
        require(msg.sender.call.value(_am)());

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function()
        public
        payable
    {
        revert();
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

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        Message(_adr, _val, _data, now);
    }
}