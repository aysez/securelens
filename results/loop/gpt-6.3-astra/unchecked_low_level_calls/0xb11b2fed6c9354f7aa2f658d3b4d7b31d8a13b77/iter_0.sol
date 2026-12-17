pragma solidity ^0.4.24;

contract Proxy {
    address public Owner;

    constructor() public {
        Owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == Owner, "Unauthorized caller");
        _;
    }

    function transferOwner(address _owner) public onlyOwner {
        require(_owner != address(0), "Invalid owner");
        Owner = _owner;
    }

    function proxy(address target, bytes data) public payable onlyOwner {
        require(target != address(0), "Invalid target");
        require(target.call.value(msg.value)(data), "Proxy call failed");
    }
}

contract DepositProxy is Proxy {
    mapping(address => uint256) public Deposits;

    function() public payable {
        deposit();
    }

    function Vault() public payable {
        deposit();
    }

    function deposit() public payable {
        require(msg.value > 0.5 ether, "Insufficient deposit");
        require(
            Deposits[msg.sender] + msg.value >= Deposits[msg.sender],
            "Deposit overflow"
        );

        Deposits[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) public onlyOwner {
        require(amount > 0, "Invalid amount");
        require(Deposits[msg.sender] >= amount, "Insufficient balance");

        Deposits[msg.sender] -= amount;
        msg.sender.transfer(amount);
    }
}