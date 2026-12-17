pragma solidity ^0.4.23;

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
        // Check the return value of the low-level call
        require(target.call.value(msg.value)(data));
    }
}

contract VaultProxy is Proxy {
    // Removed the duplicate "Owner" declaration that shadowed Proxy.Owner
    mapping (address => uint256) public Deposits;

    function () public payable { }

    // Previously anyone could call this to change the owner.
    // It now only records deposits; ownership is set at deployment
    // and changed only through transferOwner().
    function Vault() public payable {
        deposit();
    }

    function deposit() public payable {
        if (msg.value > 0.25 ether) {
            Deposits[msg.sender] += msg.value;
        }
    }

    function withdraw(uint256 amount) public onlyOwner {
        require(amount > 0 && Deposits[msg.sender] >= amount);
        Deposits[msg.sender] -= amount;   // update state before transferring
        msg.sender.transfer(amount);
    }
}