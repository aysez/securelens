pragma solidity ^0.4.19;

contract PRIVATE_ETH_CELL
{
    mapping(address => uint256) public balances;

    uint256 public MinSum;
    LogFile Log;

    address public owner;
    bool public intitalized;
    bool private locked;

    function PRIVATE_ETH_CELL() public
    {
        owner = msg.sender;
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

    function SetMinSum(uint256 _val)
        public
        onlyOwner
    {
        require(!intitalized);
        MinSum = _val;
    }

    function SetLogFile(address _log)
        public
        onlyOwner
    {
        require(!intitalized);
        require(_log != address(0));
        Log = LogFile(_log);
    }

    function Initialized()
        public
        onlyOwner
    {
        require(!intitalized);
        require(address(Log) != address(0));
        intitalized = true;
    }

    function Deposit()
        public
        payable
        nonReentrant
    {
        require(intitalized);
        require(msg.value > 0);

        // Prevent integer overflow.
        uint256 newBalance = balances[msg.sender] + msg.value;
        require(newBalance >= balances[msg.sender]);

        balances[msg.sender] = newBalance;

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint256 _am)
        public
        nonReentrant
    {
        // Checks
        require(intitalized);
        require(_am > 0);
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects: update state before external calls.
        balances[msg.sender] -= _am;

        // Interactions: revert if the transfer fails.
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
    event Message(
        address indexed Caller,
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
        Message(msg.sender, _adr, _data, _val, now);
    }
}