pragma solidity ^0.4.24;

contract Proxy {
    address public Owner;

    modifier onlyOwner {
        require(msg.sender == Owner);
        _;
    }

    constructor() public {
        Owner = msg.sender;
    }

    function transferOwner(address _owner) public onlyOwner {
        require(_owner != address(0));
        Owner = _owner;
    }

    function proxy(address target, bytes data) public payable onlyOwner {
        require(target != address(0));
        // Check the return value of the low-level call
        require(target.call.value(msg.value)(data));
    }
}

contract VaultProxy is Proxy {
    // Removed the duplicate `Owner` declaration that shadowed Proxy.Owner
    mapping (address => uint256) public Deposits;

    function () public payable { }

    // Anyone can deposit. This no longer lets the caller take ownership.
    function Vault() public payable {
        deposit();
    }

    function deposit() public payable {
        if (msg.value > 0.5 ether) {
            Deposits[msg.sender] += msg.value;
        }
    }

    function withdraw(uint256 amount) public onlyOwner {
        require(amount > 0 && Deposits[msg.sender] >= amount);
        // Update state before the external transfer
        Deposits[msg.sender] -= amount;
        msg.sender.transfer(amount);
    }
}