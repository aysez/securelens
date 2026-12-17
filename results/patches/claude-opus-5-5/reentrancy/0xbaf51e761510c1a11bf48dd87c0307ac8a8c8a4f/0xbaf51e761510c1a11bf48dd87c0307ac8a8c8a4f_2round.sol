pragma solidity ^0.4.19;

contract ETH_VAULT
{
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    // Simple reentrancy guard (covers cross-function reentrancy too)
    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function ETH_VAULT(address _log)
    public
    {
        TransferLog = Log(_log);
    }

    function Deposit()
    public
    payable
    nonReentrant
    {
        if(msg.value > MinDeposit)
        {
            balances[msg.sender] += msg.value;
            TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
        }
    }

    function CashOut(uint _am)
    public
    nonReentrant
    {
        require(_am <= balances[msg.sender]);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _am;

        // Interaction: transfer() forwards only 2300 gas and reverts on failure
        msg.sender.transfer(_am);

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function() public payable {}
}

contract Log
{
    struct Message
    {
        address Sender;
        string  Data;
        uint    Val;
        uint    Time;
    }

    uint public constant MAX_HISTORY = 100;

    Message[] public History;
    uint public nextIndex;      // ring-buffer write position
    uint public totalMessages;  // total messages ever logged

    Message LastMsg;

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function Log() public {
        owner = msg.sender;
    }

    // Lets the deployer authorize the vault as the only writer
    function setOwner(address _newOwner) public onlyOwner {
        require(_newOwner != address(0));
        owner = _newOwner;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyOwner
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;

        // Bounded storage: never grows past MAX_HISTORY entries
        if (History.length < MAX_HISTORY) {
            History.push(LastMsg);
        } else {
            History[nextIndex] = LastMsg;
        }
        nextIndex = (nextIndex + 1) % MAX_HISTORY;
        totalMessages++;
    }
}