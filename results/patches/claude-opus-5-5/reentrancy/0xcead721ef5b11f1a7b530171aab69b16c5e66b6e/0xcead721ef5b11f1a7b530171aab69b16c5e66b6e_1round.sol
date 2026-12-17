pragma solidity ^0.4.25;

contract WALLET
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
    {
        Holder storage acc = Acc[msg.sender];
        acc.balance += msg.value;
        require(acc.balance >= msg.value); // overflow check
        acc.unlockTime = _unlockTime > now ? _unlockTime : now;
        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
    public
    nonReentrant
    {
        Holder storage acc = Acc[msg.sender];
        require(acc.balance >= MinSum);
        require(acc.balance >= _am);
        require(now > acc.unlockTime);

        // Effects before interaction
        acc.balance -= _am;

        // Interaction (transfer reverts on failure, limited gas stipend)
        msg.sender.transfer(_am);

        LogFile.AddMessage(msg.sender, _am, "Collect");
    }

    function()
    public
    payable
    {
        Put(0);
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

    Message[] public History;

    address public owner;
    address public writer;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier onlyWriter() {
        require(msg.sender == writer);
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    // Set to the WALLET contract address after deployment
    function setWriter(address _writer) public onlyOwner {
        require(writer == address(0));
        writer = _writer;
    }

    function AddMessage(address _adr, uint _val, string _data)
    public
    onlyWriter
    {
        History.push(Message({
            Sender: _adr,
            Data: _data,
            Val: _val,
            Time: now
        }));
    }
}