pragma solidity ^0.4.2;

contract SimpleDAO {
    mapping (address => uint) public credit;

    bool private locked;

    modifier noReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function donate(address to) payable {
        credit[to] += msg.value;
    }

    function withdraw(uint amount) noReentrant {
        // Checks
        require(credit[msg.sender] >= amount);

        // Effects: update state BEFORE the external call
        credit[msg.sender] -= amount;

        // Interactions: transfer() forwards only 2300 gas and reverts on failure
        msg.sender.transfer(amount);
    }

    function queryCredit(address to) constant returns (uint) {
        return credit[to];
    }
}