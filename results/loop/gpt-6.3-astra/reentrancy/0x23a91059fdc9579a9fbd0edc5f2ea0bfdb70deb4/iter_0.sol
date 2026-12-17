pragma solidity ^0.4.19;

contract Log {
    event Message(
        address indexed Sender,
        uint Val,
        string Data,
        uint Time
    );

    function AddMessage(
        address _adr,
        uint _val,
        string _data
    )
        internal
    {
        Message(_adr, _val, _data, now);
    }
}

contract PrivateBank is Log {
    mapping(address => uint) public balances;

    uint public MinDeposit = 1 ether;

    bool private locked = false;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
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

        AddMessage(msg.sender, msg.value, "Deposit");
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

        AddMessage(msg.sender, _am, "CashOut");

        // Interactions
        require(msg.sender.call.value(_am)());
    }

    function() public payable {
        Deposit();
    }
}