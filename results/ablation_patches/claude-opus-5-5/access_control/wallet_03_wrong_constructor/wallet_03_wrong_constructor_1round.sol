pragma solidity ^0.4.24;

/* User can pay in and withdraw Ether.
   Fixed: creator is set once in the constructor and can no longer be hijacked
   via initWallet().
*/

contract Wallet {
    address creator;

    mapping(address => uint256) balances;

    // Real constructor: runs exactly once at deployment.
    constructor() public {
        creator = msg.sender;
    }

    // Kept for interface compatibility. It can no longer reassign ownership:
    // only the existing creator may call it, and it leaves creator unchanged.
    function initWallet() public {
        require(msg.sender == creator);
        creator = msg.sender; // no-op for the legitimate creator
    }

    function deposit() public payable {
        assert(balances[msg.sender] + msg.value > balances[msg.sender]);
        balances[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) public {
        require(amount <= balances[msg.sender]);
        balances[msg.sender] -= amount;   // effect before interaction
        msg.sender.transfer(amount);
    }

    // In an emergency the owner can migrate all funds to a different address.
    function migrateTo(address to) public {
        require(creator == msg.sender);
        to.transfer(address(this).balance);
    }
}