pragma solidity ^0.4.24;

contract PredictTheBlockHashChallenge {

    struct Guess {
        uint block;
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
        uint targetBlock = guesses[msg.sender].block;
        bytes32 userGuess = guesses[msg.sender].guess;

        require(targetBlock != 0);
        require(block.number > targetBlock);

        // Clear state before external interaction (Checks-Effects-Interactions)
        delete guesses[msg.sender];

        // blockhash() only returns valid hashes for the 256 most recent blocks
        if (block.number - targetBlock <= 256) {
            bytes32 answer = blockhash(targetBlock);
            if (answer != bytes32(0) && userGuess == answer) {
                msg.sender.transfer(2 ether);
            }
        }
    }
}