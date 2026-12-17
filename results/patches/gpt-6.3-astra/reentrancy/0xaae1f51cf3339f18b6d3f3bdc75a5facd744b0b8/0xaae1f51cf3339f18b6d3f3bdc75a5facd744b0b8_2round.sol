pragma solidity ^0.4.19;

contract DEP_BANK
{
    mapping(address => uint256) public balances;

    uint256 public MinSum;
    address public owner;

    LogFile public Log;

    bool public initialized;
    bool private locked;

    function DEP_BANK() public
    {
        owner = msg.sender;
        initialized = false;
        locked = false;
    }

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

    modifier whenInitialized()
    {
        require(initialized);
        _;
    }

    function SetMinSum(uint256 _val)
        public
        onlyOwner
    {
        require(!initialized);
        MinSum = _val;
    }

    function SetLogFile(address _log)
        public
        onlyOwner
    {
        require(!initialized);
        require(_log != address(0));

        Log = LogFile(_log);
    }

    function Initialized()
        public
        onlyOwner
    {
        require(!initialized);
        require(address(Log) != address(0));

        initialized = true;
    }

    function Deposit()
        public
        payable
        whenInitialized
        nonReentrant
    {
        require(msg.value > 0);

        // Prevent arithmetic overflow.
        uint256 newBalance = balances[msg.sender] + msg.value;
        require(newBalance >= balances[msg.sender]);

        // Update state before external interaction.
        balances[msg.sender] = newBalance;

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint256 _am)
        public
        whenInitialized
        nonReentrant
    {
        // Checks
        require(_am > 0);
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects
        balances[msg.sender] -= _am;

        // Interactions
        // Revert the entire transaction if the transfer fails.
        require(msg.sender.call.value(_am)());

        Log.AddMessage(msg.sender, _am, "Collect");
    }

    function()
        public
        payable
    {
        Deposit();
    }
}


contract LogFile
{
    // Events replace the dynamically growing storage array.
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