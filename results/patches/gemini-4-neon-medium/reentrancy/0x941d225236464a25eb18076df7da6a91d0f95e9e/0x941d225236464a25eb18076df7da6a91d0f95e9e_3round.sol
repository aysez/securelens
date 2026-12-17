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
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit()
    public
    payable
    nonReentrant
    {
        require(msg.value > MinDeposit);
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        balances[msg.sender] += msg.value;
        lastBlock = block.number;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
    public
    nonReentrant
    {
        require(_am <= balances[msg.sender] && block.number > lastBlock);

        balances[msg.sender] -= _am;
        TransferLog.AddMessage(msg.sender, _am, "CashOut");
        require(msg.sender.call.value(_am)());
    }

    function() public payable {}
}

contract Log
{
    event MessageAdded(address indexed Sender, string Data, uint Val, uint Time);

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        MessageAdded(_adr, _data, _val, now);
    }
}