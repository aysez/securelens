pragma solidity ^0.4.24;

import "../dataset/unchecked_low_level_calls/0xe894d54dca59cb53fe9cbc5155093605c7068220.sol";

// A well-behaved ERC20-like token used for the honest functional check.
contract GoodToken {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    constructor() public {
        balanceOf[msg.sender] = 1000000;
    }

    function approve(address spender, uint256 v) public returns (bool) {
        allowance[msg.sender][spender] = v;
        return true;
    }

    function transferFrom(address from, address to, uint256 v) public returns (bool) {
        require(balanceOf[from] >= v);
        require(allowance[from][msg.sender] >= v);
        balanceOf[from] -= v;
        balanceOf[to] += v;
        allowance[from][msg.sender] -= v;
        return true;
    }
}

// Malicious "token" whose transferFrom always reverts. Because airDrop does not
// check the return value of the low-level call, the airDrop reports success
// (returns true) even though no transfer ever happened. A correct fix that
// checks the call result would revert instead.
contract Attacker {
    bool public hit;

    // ERC20 transferFrom hook that always fails.
    function transferFrom(address, address, uint256) public returns (bool) {
        hit = true;
        revert();
    }

    function attack(address _airdrop) public returns (bool) {
        address[] memory tos = new address[](1);
        tos[0] = address(this);
        // caddress == this (the failing token). On the vulnerable contract this
        // returns true despite the inner call failing; a fixed contract reverts.
        return airDrop(_airdrop).transfer(address(this), address(this), tos, 1, 0);
    }
}
