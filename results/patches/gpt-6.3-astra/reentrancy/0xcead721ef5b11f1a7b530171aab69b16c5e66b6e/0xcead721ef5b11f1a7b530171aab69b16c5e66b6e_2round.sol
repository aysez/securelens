pragma solidity ^0.4.25;

contract WALLET {
    struct Holder {
        uint unlockTime;
        uint balance;
    }

    mapping(address => Holder) public Acc;

    Log LogFile;

    uint public MinSum = 1 ether;

    bool private locked = false;

    modifier nonReentrant() {
        require(!locked, "Reentrant call");
        locked = true;
        _;
        locked = false;
    }

    constructor(address log) public {
        require(log != address(0), "Invalid log address");
        LogFile = Log(log);
    }

    function Put(uint _unlockTime) public payable nonReentrant {
        Holder storage acc = Acc[msg.sender];

        // Prevent integer overflow.
        require(
            acc.balance + msg.value >= acc.balance,
            "Balance overflow"
        );

        acc.balance += msg.value;

        // Prevent an existing lock from being shortened.
        if (_unlockTime > acc.unlockTime) {
            acc.unlockTime = _unlockTime;
        }

        if (acc.unlockTime < now) {
            acc.unlockTime = now;
        }

        LogFile.AddMessage(msg.sender, msg.value, "Put");
    }

    function Collect(uint _am) public nonReentrant {
        Holder storage acc = Acc[msg.sender];

        // Checks
        require(_am > 0, "Invalid withdrawal amount");
        require(acc.balance >= MinSum, "Minimum balance required");
        require(acc.balance >= _am, "Insufficient balance");
        require(now > acc.unlockTime, "Funds are locked");

        // Effects
        acc.balance -= _am;

        // Interactions
        require(
            msg.sender.call.value(_am)(),
            "Ether transfer failed"
        );

        LogFile.AddMessage(msg.sender, _am, "Collect");
    }

    function() public payable {
        Put(0);
    }
}

contract Log {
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