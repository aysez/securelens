pragma solidity ^0.4.2;

contract SimpleDAO {
    mapping(address => uint) public credit;

    function donate(address to) public payable {
        credit[to] += msg.value;
    }

    function withdraw(uint amount) public {
        if (credit[msg.sender] >= amount) {
            // Update state before making the external call.
            credit[msg.sender] -= amount;

            // Revert the transaction if the transfer fails.
            if (!msg.sender.call.value(amount)()) {
                throw;
            }
        }
    }

    function queryCredit(address to) public constant returns (uint) {
        return credit[to];
    }
}