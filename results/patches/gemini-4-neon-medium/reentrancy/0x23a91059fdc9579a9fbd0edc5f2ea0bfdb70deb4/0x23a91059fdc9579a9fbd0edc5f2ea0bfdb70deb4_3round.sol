pragma solidity ^0.4.19;

contract PrivateBank {
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function PrivateBank(address _log) public {
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit() public payable nonReentrant {
        require(msg.value >= MinDeposit);
        require(balances[msg.sender] + msg.value >= balances[msg.sender]);

        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am) public nonReentrant {
        require(_am <= balances[msg.sender]);

        // Effects before interactions
        balances[msg.sender] -= _am;

        // Interactions
        TransferLog.AddMessage(msg.sender, _am, "CashOut");
        require(msg.sender.call.value(_am)());
    }

    function() public payable {}
}

contract Log {
    struct Message {
        address Sender;
        string Data;
        uint Val;
        uint Time;
    }

    Message[] public History;

    address public owner;
    mapping (address => bool) public authorized;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier onlyAuthorized() {
        require(msg.sender == owner || authorized[msg.sender]);
        _;
    }

    function Log() public {
        owner = msg.sender;
    }

    function authorize(address _addr) public onlyOwner {
        require(_addr != address(0));
        authorized[_addr] = true;
    }

    function revoke(address _addr) public onlyOwner {
        authorized[_addr] = false;
    }

    function AddMessage(address _adr, uint _val, string _data) public onlyAuthorized {
        Message memory newMsg = Message(_adr, _data, _val, now);
        History.push(newMsg);
    }
}