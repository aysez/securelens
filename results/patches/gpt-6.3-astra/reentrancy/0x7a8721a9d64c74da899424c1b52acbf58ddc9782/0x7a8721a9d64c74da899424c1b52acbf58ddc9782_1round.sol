pragma solidity ^0.4.19;

contract PrivateDeposit
{
    mapping(address => uint256) public balances;

    uint256 public MinDeposit = 1 ether;
    address public owner;

    Log public TransferLog;

    bool private locked = false;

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

    function PrivateDeposit() public
    {
        owner = msg.sender;
        TransferLog = new Log();
    }

    function setLog(address _lib) public onlyOwner
    {
        require(_lib != address(0));
        TransferLog = Log(_lib);
    }

    function Deposit() public payable nonReentrant
    {
        require(msg.value >= MinDeposit);

        // Prevent integer overflow.
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        balances[msg.sender] += msg.value;

        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint256 _am) public nonReentrant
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

    function() public payable
    {
        Deposit();
    }
}

contract Log
{
    event Message(
        address indexed Sender,
        uint256 Val,
        string Data,
        uint256 Time
    );

    function AddMessage(
        address _adr,
        uint256 _val,
        string _data
    )
        public
    {
        Message(_adr, _val, _data, now);
    }
}