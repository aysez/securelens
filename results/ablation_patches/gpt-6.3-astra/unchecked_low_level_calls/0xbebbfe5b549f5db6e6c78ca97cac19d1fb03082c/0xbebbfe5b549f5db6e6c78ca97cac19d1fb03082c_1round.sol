pragma solidity ^0.4.24;

contract Proxy {
    address private proxyOwner = msg.sender;

    modifier onlyOwner() {
        if (msg.sender == proxyOwner) _;
    }

    function transferOwner(address _owner) public onlyOwner {
        proxyOwner = _owner;
    }

    function proxy(address target, bytes data) public payable {
        require(target.call.value(msg.value)(data), "External call failed");
    }
}

contract VaultProxy is Proxy {
    address public Owner;
    mapping(address => uint256) public Deposits;

    function () public payable { }

    function Vault() public payable {
        if (msg.sender == tx.origin) {
            Owner = msg.sender;
            deposit();
        }
    }

    function deposit() public payable {
        if (msg.value > 0.5 ether) {
            Deposits[msg.sender] += msg.value;
        }
    }

    function withdraw(uint256 amount) public onlyOwner {
        if (amount > 0 && Deposits[msg.sender] >= amount) {
            Deposits[msg.sender] -= amount;
            msg.sender.transfer(amount);
        }
    }
}