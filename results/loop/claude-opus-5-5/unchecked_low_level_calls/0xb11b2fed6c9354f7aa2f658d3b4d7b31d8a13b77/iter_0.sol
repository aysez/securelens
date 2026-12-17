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
        // Check the return value of the low-level call
        require(target.call.value(msg.value)(data));
    }
}

contract DepositProxy is Proxy {
    // Removed the shadowing `address public Owner;` declaration;
    // the inherited Proxy.Owner is now the single source of truth.
    mapping (address => uint256) public Deposits;

    function () public payable { }

    function Vault() public payable {
        if (msg.sender == tx.origin) {
            // Only allow initialization if ownership has not been set
            if (Owner == address(0)) {
                Owner = msg.sender;
            }
            deposit();
        }
    }

    function deposit() public payable {
        require(msg.value > 0.5 ether);
        Deposits[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) public onlyOwner {
        require(amount > 0 && Deposits[msg.sender] >= amount);
        Deposits[msg.sender] -= amount;   // effects before interaction
        msg.sender.transfer(amount);
    }
}