pragma solidity ^0.4.2;`):

```solidity
pragma solidity ^0.4.2;

contract SimpleDAO {
    mapping (address => uint) public credit;

    // Simple reentrancy lock (works on 0.4.x, no external libraries needed)
    bool private locked;

    modifier noReentrancy() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function donate(address to) payable noReentrancy {
        credit[to] += msg.value;
    }

    function withdraw(uint amount) noReentrancy {
        // Checks
        require(credit[msg.sender] >= amount);

        // Effects: update state BEFORE the external call
        credit[msg.sender] -= amount;

        // Interactions: external call last, and revert everything if it fails
        require(msg.sender.call.value(amount)());
    }

    function queryCredit(address to) constant returns (uint) {
        return credit[to];
    }
}