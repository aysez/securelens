pragma solidity ^0.4.24;

contract PredictTheBlockHashChallenge {

    struct Guess {
        uint256 block;
        bytes32 guess;
    }

    mapping(address => Guess) guesses;

    constructor() public payable {
        require(msg.value == 1 ether);
    }

    function lockInGuess(bytes32 hash) public payable {
        require(guesses[msg.sender].block == 0);
        require(msg.value == 1 ether);

        guesses[msg.sender].guess = hash;
        guesses[msg.sender].block = block.number + 1;
    }

    function settle() public {
        uint256 targetBlock = guesses[msg.sender].block;

        require(targetBlock != 0);               // must have an active guess
        require(block.number > targetBlock);     // target block must be mined

        bytes32 answer = blockhash(targetBlock);
        bytes32 userGuess = guesses[msg.sender].guess;

        // Reset state before any external interaction (checks-effects-interactions)
        guesses[msg.sender].block = 0;
        guesses[msg.sender].guess = bytes32(0);

        // blockhash is only available for the most recent 256 blocks.
        // Past that it returns 0, which would let a guess of 0x0 always win.
        // Settling too late is therefore treated as a loss.
        if (block.number - targetBlock > 256 || answer == bytes32(0)) {
            return;
        }

        if (userGuess == answer) {
            msg.sender.transfer(2 ether);
        }
    }
}