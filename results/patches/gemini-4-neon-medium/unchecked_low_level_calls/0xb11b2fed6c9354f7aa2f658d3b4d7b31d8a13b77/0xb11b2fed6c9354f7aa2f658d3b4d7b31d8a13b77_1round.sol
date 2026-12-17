pragma solidity ^0.4.24;

contract Proxy {
    address public Owner = msg.sender;

    modifier onlyOwner {
        require(msg.sender == Owner);
        _;
    }

    function transferOwner(address _owner) public onlyOwner {
        require(_owner != address(0));
        Owner = _owner;
    }

    function proxy(address target, bytes data) public payable onlyOwner {
        bool success = target.call.value(msg.value)(data);
        require(success);
    }
}

contract DepositProxy is Proxy {
    mapping (address => uint256) public Deposits;

    function () public payable { }

    function Vault() public payable onlyOwner {
        deposit();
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