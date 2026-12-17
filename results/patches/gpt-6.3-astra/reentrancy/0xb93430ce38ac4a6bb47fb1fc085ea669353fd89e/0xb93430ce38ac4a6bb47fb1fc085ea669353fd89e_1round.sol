pragma solidity ^0.4.19;

contract PrivateBank {
    mapping(address => uint256) public balances;

    uint256 public MinDeposit = 1 ether;

    Log TransferLog;
    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function PrivateBank(address _lib) public {
        require(_lib != address(0));
        TransferLog = Log(_lib);
    }

    function Deposit() public payable nonReentrant {
        require(msg.value >= MinDeposit);
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        balances[msg.sender] += msg.value;

        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint256 _am) public nonReentrant {
        // Checks
        require(_am > 0);
        require(_am <= balances[msg.sender]);

        // Effects
        balances[msg.sender] -= _am;

        // Interactions
        require(msg.sender.call.value(_am)());

        TransferLog.AddMessage(msg.sender, _am, "CashOut");
    }

    function() public payable {
        Deposit();
    }
}

contract Log {
    struct Message {
        address Sender;
        string Data;
        uint256 Val;
        uint256 Time;
    }

    mapping(uint256 => Message) public History;
    uint256 public historyCount;

    function AddMessage(
        address _adr,
        uint256 _val,
        string _data
    )
        public
    {
        require(historyCount < uint256(-1));

        History[historyCount] = Message({
            Sender: _adr,
            Data: _data,
            Val: _val,
            Time: now
        });

        historyCount++;
    }
}