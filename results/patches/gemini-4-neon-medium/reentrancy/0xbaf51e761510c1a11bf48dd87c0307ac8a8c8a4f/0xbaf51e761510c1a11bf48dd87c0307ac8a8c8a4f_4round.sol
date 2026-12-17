pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    function ETH_VAULT(address _log)
    public
    {
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit()
    public
    payable
    {
        require(msg.value > MinDeposit);
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
    public
    {
        require(_am <= balances[msg.sender]);

        balances[msg.sender] -= _am;
        TransferLog.AddMessage(msg.sender, _am, "CashOut");
        require(msg.sender.call.value(_am)());
    }

    function() public payable {}
}

contract Log
{
    event MessageLogged(
        address indexed Sender,
        string Data,
        uint Val,
        uint Time
    );

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        MessageLogged(_adr, _data, _val, now);
    }
}