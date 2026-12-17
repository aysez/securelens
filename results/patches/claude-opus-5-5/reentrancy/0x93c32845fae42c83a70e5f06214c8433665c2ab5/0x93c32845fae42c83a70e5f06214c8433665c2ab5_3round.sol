pragma solidity ^0.4.25;

contract X_WALLET
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping (address => Holder) public Acc;

    Log LogFile;

    uint public MinSum = 1 ether;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    constructor(address log) public {
        LogFile = Log(log);
    }

    function Put(uint _unlockTime)
    public
    payable
    nonReentrant
    {
        _put(_unlockTime);
    }

    function _put(uint _unlockTime)
    internal
    {
        Holder storage acc = Acc[msg.sender];
        require(acc.balance + msg.value >= acc.balance); // overflow check
        acc.balance += msg.value;
        acc.unlockTime = _unlockTime > now ? _unlockTime : now;
        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        require(acc.balance >= MinSum && acc.balance >= _am && now > acc.unlockTime);

        // Effects before interaction
        acc.balance -= _am;

        // Interaction
        require(msg.sender.call.value(_am)());

        LogFile.AddMessage(msg.sender, _am, "Collect");
    }

    function()
    public
    payable
    nonReentrant
    {
        _put(0);
    }
}


contract Log
{
    struct Message
    {
        address Sender;
        string  Data;
        uint Val;
        uint  Time;
    }

    uint constant MAX_HISTORY = 1000;

    Message[] public History;
    uint public nextIndex;

    Message LastMsg;

    address public owner;
    address public wallet;

    constructor() public {
        owner = msg.sender;
    }

    // One-time binding of the wallet allowed to write to the log
    function setWallet(address _wallet) public {
        require(msg.sender == owner);
        require(wallet == address(0) && _wallet != address(0));
        wallet = _wallet;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    {
        require(msg.sender == wallet);

        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;

        // Bounded ring buffer: array length never exceeds MAX_HISTORY
        if (History.length < MAX_HISTORY) {
            History.push(LastMsg);
        } else {
            History[nextIndex] = LastMsg;
        }
        nextIndex = (nextIndex + 1) % MAX_HISTORY;
    }
}