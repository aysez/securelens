pragma solidity ^0.4.19;

contract ETH_FUND
{
    mapping(address => uint256) public balances;

    uint256 public MinDeposit = 1 ether;

    Log TransferLog;

    mapping(address => uint256) private lastBlock;

    bool private locked = false;

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function ETH_FUND(address _log) public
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

        // Prevent integer overflow.
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        // Update state before external calls.
        balances[msg.sender] += msg.value;
        lastBlock[msg.sender] = block.number;

        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint256 _am)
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

    function() public payable
    {
        Deposit();
    }
}

contract Log
{
    event Message(
        address indexed Sender,
        string Data,
        uint256 Val,
        uint256 Time
    );

    function AddMessage(
        address _adr,
        uint256 _val,
        string _data
    )
        public
    {
        Message(_adr, _data, _val, now);
    }
}