pragma solidity ^0.4.23;

contract Proxy {
    address public Owner;

    constructor() public {
        Owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == Owner);
        _;
    }

    function transferOwner(address _owner) public onlyOwner {
        require(_owner != address(0));
        Owner = _owner;
    }

    function proxy(address target, bytes data) public payable onlyOwner {
        require(target != address(0));
        require(target.call.value(msg.value)(data));
    }
}

contract VaultProxy is Proxy {
    mapping(address => uint256) public Deposits;

    function () public payable {
        deposit();
    }

    function Vault() public payable {
        deposit();
    }

    function deposit() public payable {
        require(msg.value > 0.25 ether);

        uint256 newBalance = Deposits[msg.sender] + msg.value;
        require(newBalance >= Deposits[msg.sender]);

        Deposits[msg.sender] = newBalance;
    }

    function withdraw(uint256 amount) public onlyOwner {
        require(amount > 0);
        require(Deposits[msg.sender] >= amount);

        Deposits[msg.sender] -= amount;
        msg.sender.transfer(amount);
    }
}