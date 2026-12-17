pragma solidity ^0.4.18;

contract Reentrance {

  mapping(address => uint) public balances;

  // Reentrancy guard: only blocks nested (re-entrant) calls, never a normal call
  bool private locked;

  modifier nonReentrant() {
    require(!locked);
    locked = true;
    _;
    locked = false;
  }

  function donate(address _to) public payable {
    balances[_to] += msg.value;
  }

  function balanceOf(address _who) public view returns (uint balance) {
    return balances[_who];
  }

  function withdraw(uint _amount) public nonReentrant {
    // Same check as the original: no revert, just do nothing if funds are insufficient
    if (balances[msg.sender] >= _amount) {
      // Effects: deduct the balance BEFORE the external call
      balances[msg.sender] -= _amount;

      // Interactions: external call last
      if (!msg.sender.call.value(_amount)()) {
        // The transfer failed, so give the balance back (no funds are lost)
        balances[msg.sender] += _amount;
      }
    }
  }

  function() public payable {}
}