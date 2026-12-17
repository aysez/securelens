pragma solidity ^0.4.24;
import "../dataset/unchecked_low_level_calls/0x39cfd754c85023648bf003bea2dd498c5612abfa.sol";

// A well-behaved ERC20-like token used for the honest functional flow.
contract GoodToken {
    mapping(address => uint256) public balanceOf;

    function GoodToken() public {
        balanceOf[msg.sender] = 1000000;
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        require(balanceOf[msg.sender] >= amount);
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}

// Malicious "token" whose transfer always reverts. Because the bank uses an
// unchecked low-level call, the bank's bookkeeping is wiped (holder's claim
// zeroed) even though the transfer never happened -> the holder loses funds.
// A correct fix (require(token.call(...))) would revert instead.
contract Attacker {
    function transfer(address, uint256) public returns (bool) {
        revert();
    }
}
