pragma solidity ^0.4.19;

contract PrivateBank
{
    mapping(address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    bool private locked = false;

    modifier nonReentrant()
    {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function PrivateBank(address _log) public
    {
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit()
        public
        payable
        nonReentrant
    {
        require(msg.value >= MinDeposit);

        // Prevent arithmetic overflow.
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        balances[msg.sender] += msg.value;

        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am)
        public
        nonReentrant
    {
        // Checks
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects
        balances[msg.sender] -= _am;

        // Interactions
        require(msg.sender.call.value(_am)());

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function() public payable {}
}

contract Log
{
    struct Message
    {
        address Sender;
        string Data;
        uint Val;
        uint Time;
    }

    mapping(uint => Message) public History;

    uint public historyCount = 0;

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        // Prevent counter overflow.
        require(historyCount < uint(-1));

        History[historyCount] = Message(
            _adr,
            _data,
            _val,
            now
        );

        historyCount += 1;
    }
}