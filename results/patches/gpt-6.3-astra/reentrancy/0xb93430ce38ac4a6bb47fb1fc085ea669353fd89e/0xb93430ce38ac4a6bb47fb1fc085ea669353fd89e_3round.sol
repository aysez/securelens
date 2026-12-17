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

    function PrivateBank(address _lib) public
    {
        require(_lib != address(0));
        TransferLog = Log(_lib);
    }

    function Deposit() public payable nonReentrant
    {
        require(msg.value >= MinDeposit);

        // Prevent arithmetic overflow.
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        balances[msg.sender] += msg.value;

        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am) public nonReentrant
    {
        // Checks
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects: update balance before external calls.
        balances[msg.sender] -= _am;

        // Interactions: revert if the transfer fails.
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
    struct Message
    {
        address Sender;
        string Data;
        uint Val;
        uint Time;
    }

    mapping(uint => Message) public History;

    uint public messageCount = 0;

    function AddMessage(address _adr, uint _val, string _data)
        public
    {
        require(messageCount < uint(-1));

        History[messageCount] = Message(
            _adr,
            _data,
            _val,
            now
        );

        messageCount++;
    }
}