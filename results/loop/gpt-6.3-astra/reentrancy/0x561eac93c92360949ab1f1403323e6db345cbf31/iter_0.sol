pragma solidity ^0.4.19;

contract LogFile
{
    struct Message
    {
        address Sender;
        string Data;
        uint256 Val;
        uint256 Time;
    }

    // Replace the dynamic array with a mapping.
    mapping(uint256 => Message) public History;
    uint256 public messageCount;

    address public owner;

    function LogFile() public
    {
        owner = msg.sender;
    }

    function AddMessage(
        address _adr,
        uint256 _val,
        string _data
    )
        public
    {
        require(msg.sender == owner);
        require(messageCount < uint256(-1));

        History[messageCount] = Message(
            _adr,
            _data,
            _val,
            now
        );

        messageCount += 1;
    }
}

contract BANK_SAFE
{
    mapping(address => uint256) public balances;

    uint256 public MinSum;
    LogFile public Log;

    bool private locked;

    // Prevent reentrancy across deposit and withdrawal functions.
    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    // Initialize configuration securely during deployment.
    function BANK_SAFE(uint256 _minSum) public
    {
        MinSum = _minSum;
        Log = new LogFile();
    }

    function Deposit()
        public
        payable
        nonReentrant
    {
        require(msg.value > 0);

        // Prevent arithmetic overflow.
        require(balances[msg.sender] <= uint256(-1) - msg.value);

        balances[msg.sender] += msg.value;

        Log.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint256 _am)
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