pragma solidity ^0.4.24;

/* User can add pay in and withdraw Ether.
   Fixed: creator is set once, at deployment, by a real constructor.
   initWallet() is kept for interface compatibility but can no longer
   overwrite an already-initialized creator.
*/

contract Wallet {
    address creator;

    mapping(address => uint256) balances;

    // Real constructor: runs exactly once, at deployment.
    constructor() public {
        creator = msg.sender;
    }

    // Kept for interface compatibility. It only works if creator was never
    // set, which cannot happen because the constructor always sets it.
    // So it cannot be used to hijack the creator role.
    function initWallet() public {
        require(creator == address(0));
        creator = msg.sender;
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