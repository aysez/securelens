pragma solidity ^0.4.19;

contract PrivateBank {
    mapping (address => uint) public balances;

    uint public MinDeposit = 1 ether;

    Log TransferLog;

    function PrivateBank(address _log) public {
        require(_log != address(0));
        TransferLog = Log(_log);
    }

    function Deposit() public payable {
        require(msg.value >= MinDeposit);
        balances[msg.sender] += msg.value;
        TransferLog.AddMessage(msg.sender, msg.value, "Deposit");
    }

    function CashOut(uint _am) public {
        require(_am <= balances[msg.sender]);
        balances[msg.sender] -= _am;
        msg.sender.transfer(_am);
        TransferLog.AddMessage(msg.sender, _am, "CashOut");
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

    address public owner;
    address public authorized;
    mapping (uint => Message) public History;
    uint public HistoryCount;

    function Log() public {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    modifier onlyAuthorized() {
        require(msg.sender == owner || msg.sender == authorized);
        _;
    }

    function setAuthorized(address _authorized) public onlyOwner {
        authorized = _authorized;
    }

    function AddMessage(address _adr, uint _val, string _data) public onlyAuthorized {
        History[HistoryCount] = Message({
            Sender: _adr,
            Data: _data,
            Val: _val,
            Time: now
        });
        HistoryCount += 1;
    }
}