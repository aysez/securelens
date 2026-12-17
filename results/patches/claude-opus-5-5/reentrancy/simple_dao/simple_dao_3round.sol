pragma solidity ^0.4.2;

contract SimpleDAO {
    mapping (address => uint) public credit;

    function donate(address to) payable {
        credit[to] += msg.value;
    }

    function withdraw(uint amount) {
        if (credit[msg.sender] >= amount) {
            // Effects: update state BEFORE the external call
            credit[msg.sender] -= amount;

            // Interaction: external call last
            bool res = msg.sender.call.value(amount)();
            if (!res) {
                throw; // revert the state change if the transfer fails
            }
        }
    }

    function queryCredit(address to) constant returns (uint) {
        return credit[to];
    }
}