pragma solidity ^0.4.19;

contract PRIVATE_ETH_CELL
{
    mapping(address => uint256) public balances;

    uint public MinSum;
    LogFile public Log;

    address public owner;
    bool public initialized;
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
        require(address(Log) != address(0));

        initialized = true;
    }

    function Deposit()
        public
        payable
        nonReentrant
    {
        require(initialized);
        require(msg.value > 0);

        // Prevent integer overflow.
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        balances[msg.sender] += msg.value;

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        nonReentrant
    {
        // Checks
        require(initialized);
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

contract LogFile
{
    address public owner;
    address public authorizedCell;

    event Message(
        address indexed Sender,
        string Data,
        uint Val,
        uint Time
    );

    function LogFile() public
    {
        owner = msg.sender;
    }

    function SetAuthorizedCell(address _cell) public
    {
        require(msg.sender == owner);
        require(authorizedCell == address(0));
        require(_cell != address(0));

        authorizedCell = _cell;
    }

    function AddMessage(
        address _adr,
        uint _val,
        string _data
    )
        public
    {
        require(msg.sender == authorizedCell);

        Message(_adr, _data, _val, now);
    }
}