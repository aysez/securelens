pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping(address => uint) public balances;

    Log TransferLog;

    uint public MinDeposit = 1 ether;

    bool private locked = false;

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function ETH_VAULT(address _log)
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

        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
        public
        nonReentrant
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
        revert();
    }
}

contract Log
{
    event Message(
        address indexed Sender,
        string Data,
        uint Val,
        uint Time
    );

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        Message(_adr, _data, _val, now);
    }
}