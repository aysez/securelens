pragma solidity ^0.4.19;

contract ACCURAL_DEPOSIT
{
    mapping(address => uint256) public balances;

    uint256 public MinSum = 1 ether;

    LogFile public Log;
    address public owner;

    bool public initialized;
    bool private locked;

    function ACCURAL_DEPOSIT() public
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

    function SetMinSum(uint256 _val) public onlyOwner
    {
        require(!initialized);
        MinSum = _val;
    }

    function SetLogFile(address _log) public onlyOwner
    {
        require(!initialized);
        require(_log != address(0));
        Log = LogFile(_log);
    }

    function Initialized() public onlyOwner
    {
        require(!initialized);
        initialized = true;
    }

    function Deposit() public payable nonReentrant
    {
        require(msg.value > 0);

        // Prevent integer overflow.
        uint256 newBalance = balances[msg.sender] + msg.value;
        require(newBalance >= balances[msg.sender]);

        balances[msg.sender] = newBalance;

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint256 _am) public nonReentrant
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

    function() public payable
    {
        Deposit();
    }
}

contract LogFile
{
    address public authorizedContract;

    event Message(
        address indexed Sender,
        uint256 Val,
        string Data,
        uint256 Time
    );

    function LogFile() public
    {
        authorizedContract = msg.sender;
    }

    function AddMessage(
        address _adr,
        uint256 _val,
        string _data
    )
        public
    {
        require(msg.sender == authorizedContract);

        Message(_adr, _val, _data, now);
    }
}