pragma solidity ^0.4.25;

contract WALLET
{
    struct Holder
    {
        uint unlockTime;
        uint balance;
    }

    mapping(address => Holder) public Acc;

    Log private LogFile;

    uint public MinSum = 1 ether;

    bool private locked = false;

    // Prevents reentrancy across deposit and withdrawal functions.
    modifier nonReentrant()
    {
        require(!locked, "Reentrant call");
        locked = true;
        _;
        locked = false;
    }

    constructor(address log) public
    {
        require(log != address(0), "Invalid log address");
        LogFile = Log(log);
    }

    function Put(uint _unlockTime)
        public
        payable
        nonReentrant
    {
        require(msg.value > 0, "Invalid deposit amount");

        Holder storage acc = Acc[msg.sender];

        // Prevent arithmetic overflow.
        require(
            acc.balance + msg.value >= acc.balance,
            "Balance overflow"
        );

        acc.balance += msg.value;

        // Prevent shortening an existing lock period.
        uint newUnlockTime = _unlockTime > now
            ? _unlockTime
            : now;

        if (newUnlockTime > acc.unlockTime)
        {
            acc.unlockTime = newUnlockTime;
        }

        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am)
        public
        nonReentrant
    {
        Holder storage acc = Acc[msg.sender];

        // Checks
        require(_am > 0, "Invalid withdrawal amount");
        require(acc.balance >= MinSum, "Minimum balance not met");
        require(acc.balance >= _am, "Insufficient balance");
        require(now > acc.unlockTime, "Funds are locked");

        // Effects: update state before external calls.
        acc.balance -= _am;

        // Interactions: revert if the transfer fails.
        require(
            msg.sender.call.value(_am)(),
            "Ether transfer failed"
        );

        LogFile.AddMessage(msg.sender, _am, "Collect");
    }

    function() public payable
    {
        Put(0);
    }
}


contract Log
{
    // Event-based logging avoids an unbounded storage array.
    event Message(
        address indexed Sender,
        string Data,
        uint Val,
        uint Time
    );

    function AddMessage(
        address _adr,
        uint _val,
        string _data
    )
        public
    {
        emit Message(_adr, _data, _val, now);
    }
}