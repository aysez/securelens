pragma solidity ^0.4.24;

contract Proxy {
    address public Owner;

    constructor() public {
        Owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == Owner, "Unauthorized");
        _;
    }

    function transferOwner(address _owner) public onlyOwner {
        require(_owner != address(0), "Invalid owner");
        Owner = _owner;
    }

    function proxy(address target, bytes data) public payable {
        require(
            target.call.value(msg.value)(data),
            "External call failed"
        );
    }
}

contract VaultProxy is Proxy {
    mapping(address => uint256) public Deposits;

    function () public payable { }

    function Vault() public payable onlyOwner {
        deposit();
    }

    function deposit() public payable {
        if (msg.value > 0.5 ether) {
            uint256 newBalance = Deposits[msg.sender] + msg.value;
            require(newBalance >= Deposits[msg.sender], "Overflow");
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