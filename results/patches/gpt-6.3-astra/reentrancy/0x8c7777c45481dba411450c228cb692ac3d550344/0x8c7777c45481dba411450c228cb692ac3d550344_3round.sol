pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping(address => uint256) public balances;

    Log TransferLog;

    uint256 public MinDeposit = 1 ether;

    bool private locked = false;

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function ETH_VAULT(address _log) public
    {
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit() public payable nonReentrant
    {
        require(msg.value > MinDeposit);

        uint256 newBalance = balances[msg.sender] + msg.value;
        require(newBalance >= balances[msg.sender]);

        balances[msg.sender] = newBalance;

        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint256 _am) public nonReentrant
    {
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Update the balance before transferring Ether.
        balances[msg.sender] -= _am;

        // Revert the entire transaction if the transfer fails.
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
        uint256 Val,
        string Data,
        uint256 Time
    );

    function AddMessage(
        address _adr,
        uint256 _val,
        string _data
    )
        public
    {
        Message(_adr, _val, _data, now);
    }
}