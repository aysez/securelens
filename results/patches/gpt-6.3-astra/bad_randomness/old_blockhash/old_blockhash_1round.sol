pragma solidity ^0.4.24;

contract PredictTheBlockHashChallenge {

    struct Guess {
        uint256 blockNumber;
        bytes32 prediction;
    }

    mapping(address => Guess) private guesses;

    constructor() public payable {
        require(msg.value == 1 ether);
    }

    function lockInGuess(bytes32 hash) public payable {
        require(guesses[msg.sender].blockNumber == 0);
        require(msg.value == 1 ether);
        require(hash != bytes32(0));

        guesses[msg.sender] = Guess(block.number + 1, hash);
    }

    function settle() public {
        Guess memory userGuess = guesses[msg.sender];

        // Ensure an active guess exists.
        require(userGuess.blockNumber != 0);
        require(block.number > userGuess.blockNumber);

        // Clear state before transferring funds.
        delete guesses[msg.sender];

        // Expired guesses automatically lose.
        if (block.number - userGuess.blockNumber > 256) {
            return;
        }

        bytes32 answer = blockhash(userGuess.blockNumber);

        require(answer != bytes32(0));

        if (userGuess.prediction == answer) {
            msg.sender.transfer(2 ether);
        }
    }
}