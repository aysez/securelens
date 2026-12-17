pragma solidity ^0.4.19;

contract LogFile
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

contract PERSONAL_BANK
{
    mapping(address => uint256) public balances;

    uint public MinSum = 1 ether;

    LogFile Log;

    address public owner;

    bool public initialized;
    bool private locked;

    function PERSONAL_BANK() public
    {
        owner = msg.sender;
        Log = new LogFile();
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

    function SetMinSum(uint _val)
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
        initialized = true;
    }

    function Deposit()
        public
        payable
        nonReentrant
    {
        require(msg.value > 0);

        uint256 newBalance = balances[msg.sender] + msg.value;

        // Prevent integer overflow.
        require(newBalance >= balances[msg.sender]);

        balances[msg.sender] = newBalance;

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        nonReentrant
    {
        // Checks
        require(_am > 0);
        require(balances[msg.sender] >= MinSum);
        require(balances[msg.sender] >= _am);

        // Effects
        balances[msg.sender] -= _am;

        // Interactions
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