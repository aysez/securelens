pragma solidity ^0.4.23;

contract Proxy {
    address public Owner;

    constructor() public {
        Owner = msg.sender;
    }

    modifier onlyOwner() {
        if (msg.sender == Owner) _;
    }

    function transferOwner(address _owner) public onlyOwner {
        Owner = _owner;
    }

    function proxy(address target, bytes data) public payable {
        require(target.call.value(msg.value)(data));
    }
}

contract VaultProxy is Proxy {
    mapping(address => uint256) public Deposits;

    function () public payable {
    }

    function Vault() public payable {
        if (msg.sender == tx.origin) {
            deposit();
        }
    }

    function deposit() public payable {
        if (msg.value > 0.25 ether) {
            uint256 newBalance = Deposits[msg.sender] + msg.value;
            require(newBalance >= Deposits[msg.sender]);
            Deposits[msg.sender] = newBalance;
        }
    }

    function withdraw(uint256 amount) public onlyOwner {
        if (amount > 0 && Deposits[msg.sender] >= amount) {
            Deposits[msg.sender] -= amount;
            msg.sender.transfer(amount);
        }
    }
}