pragma solidity ^0.4.24;

import "../dataset/unchecked_low_level_calls/0x4051334adc52057aca763453820cb0e045076ef3.sol";

contract MockToken {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 v) public {
        balanceOf[to] += v;
    }

    function approve(address spender, uint256 v) public returns (bool) {
        allowance[msg.sender][spender] = v;
        return true;
    }

    function transferFrom(address from, address to, uint256 v) public returns (bool) {
        require(balanceOf[from] >= v);
        require(allowance[from][msg.sender] >= v);
        balanceOf[from] -= v;
        allowance[from][msg.sender] -= v;
        balanceOf[to] += v;
        return true;
    }
}

contract Attacker {
    airdrop public drop;

    constructor(address _drop) public {
        drop = airdrop(_drop);
    }

    // Attacker owns no tokens and granted no allowance, so the inner
    // transferFrom will always fail. A correctly fixed airdrop must revert;
    // the vulnerable one swallows the failed low-level call and returns true.
    function attack(address token, address to) public returns (bool) {
        address[] memory tos = new address[](1);
        tos[0] = to;
        return drop.transfer(address(this), token, tos, 1000);
    }
}
