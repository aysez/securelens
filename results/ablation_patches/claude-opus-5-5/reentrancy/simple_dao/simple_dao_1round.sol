pragma solidity ^0.4.2;

contract SimpleDAO {
  mapping (address => uint) public credit;

  function donate(address to) payable {
    credit[to] += msg.value;
  }

  function withdraw(uint amount) {
    if (credit[msg.sender] >= amount) {
      // Effects: reduce the balance BEFORE the external call (checks-effects-interactions).
      // A reentrant call to withdraw() will see the reduced credit and cannot drain funds.
      credit[msg.sender] -= amount;

      // Interactions
      bool res = msg.sender.call.value(amount)();

      // If the transfer failed, no ether left the contract, so restore the credit
      // instead of reverting (keeps the original non-reverting behaviour).
      if (!res) {
        credit[msg.sender] += amount;
      }
    }
  }

  function queryCredit(address to) returns (uint){
    return credit[to];
  }
}