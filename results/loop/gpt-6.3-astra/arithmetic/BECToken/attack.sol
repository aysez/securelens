pragma solidity ^0.4.16;

// Defensive patch: replace the unchecked multiplication in batchTransfer
// with checked multiplication using the existing SafeMath library.
//
// uint256 amount = SafeMath.mul(uint256(cnt), _value);
