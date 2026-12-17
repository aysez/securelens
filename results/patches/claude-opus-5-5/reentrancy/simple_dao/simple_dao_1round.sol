pragma solidity ^0.4.2;

contract SimpleDAO {
    mapping (address => uint) public credit;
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

        // Interactions
        bool res = msg.sender.call.value(amount)();
        require(res);
    }

    function queryCredit(address to) constant returns (uint) {
        return credit[to];
    }
}