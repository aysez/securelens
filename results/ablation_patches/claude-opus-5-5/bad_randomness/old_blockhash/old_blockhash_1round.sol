pragma solidity ^0.4.24;

//Based on the Capture the Ether challenge at https://capturetheether.com/challenges/lotteries/predict-the-block-hash/
// Fix: blockhash() returns 0 for blocks older than 256 blocks (and for the
// current/future block). A settlement where the target block hash is no
// longer available is treated as a loss, so guessing 0x0 and waiting no
// longer wins.
contract PredictTheBlockHashChallenge {

    struct guess {
        uint block;
        bytes32 guess;
    }

    mapping(address => guess) guesses;

    constructor() public payable {
        require(msg.value == 1 ether);
    }

    function lockInGuess(bytes32 hash) public payable {
        require(guesses[msg.sender].block == 0);
        require(msg.value == 1 ether);

        guesses[msg.sender].guess = hash;
        guesses[msg.sender].block  = block.number + 1;
    }

    function settle() public {
        uint256 targetBlock = guesses[msg.sender].block;
        require(block.number > targetBlock);

        bytes32 answer = blockhash(targetBlock);
        bytes32 userGuess = guesses[msg.sender].guess;

        // Effects before interactions
        guesses[msg.sender].block = 0;
        guesses[msg.sender].guess = bytes32(0);

        // blockhash is only available for the most recent 256 blocks; beyond
        // that it returns 0. Settling after the hash is unavailable is a loss,
        // which removes the "guess 0 and wait" exploit (and also covers callers
        // with no active guess, whose stored block/guess are both 0).
        if (block.number - targetBlock > 256 || answer == bytes32(0)) {
            return;
        }

        if (userGuess == answer) {
            msg.sender.transfer(2 ether);
        }
    }
}