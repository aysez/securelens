pragma solidity ^0.4.21;

contract GuessTheRandomNumberChallenge {
    struct Guess {
        uint8 number;
        uint256 settlementBlock;
        bool active;
    }

    address public owner;
    bool public solved;
    mapping(address => Guess) public guesses;

    event GuessCommitted(address indexed player, uint8 number, uint256 settlementBlock);
    event GuessSettled(address indexed player, uint8 guess, uint8 answer, bool won);

    function GuessTheRandomNumberChallenge() public payable {
        require(msg.value == 1 ether);
        owner = msg.sender;
    }

    // Uses a flag instead of a strict equality on the balance,
    // which can be manipulated via forced ether transfers.
    function isComplete() public view returns (bool) {
        return solved;
    }

    // Step 1: commit the guess. The answer will be derived from a block that
    // does not exist yet, so it cannot be predicted or read from storage.
    function guess(uint8 n) public payable {
        require(!solved);
        require(msg.value == 1 ether);
        require(!guesses[msg.sender].active);

        uint256 target = block.number + 1;
        guesses[msg.sender] = Guess({
            number: n,
            settlementBlock: target,
            active: true
        });

        emit GuessCommitted(msg.sender, n, target);
    }

    // Step 2: after the target block is mined, settle the guess.
    function settle() public {
        Guess storage g = guesses[msg.sender];
        require(g.active);
        require(block.number > g.settlementBlock);

        uint8 playerGuess = g.number;
        uint256 target = g.settlementBlock;

        // Effects before interactions
        g.active = false;

        // blockhash only works for the 256 most recent blocks; beyond that it
        // returns 0, which would make the answer predictable. Forfeit instead.
        if (block.number - target > 256) {
            emit GuessSettled(msg.sender, playerGuess, 0, false);
            return;
        }

        bytes32 hash = block.blockhash(target);
        require(hash != bytes32(0));

        uint8 answer = uint8(keccak256(hash, msg.sender));
        bool won = (playerGuess == answer);

        emit GuessSettled(msg.sender, playerGuess, answer, won);

        if (won && !solved) {
            solved = true;
            // Pay out whatever is available (at least the 2 ether prize).
            uint256 prize = address(this).balance;
            msg.sender.transfer(prize);
        }
    }
}