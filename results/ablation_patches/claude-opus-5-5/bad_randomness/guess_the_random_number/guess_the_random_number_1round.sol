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

    // Sum of stakes belonging to guesses that are committed but not yet settled.
    uint256 internal pendingStakes;

    event GuessCommitted(address indexed player, uint8 number, uint256 settlementBlock);
    event GuessSettled(address indexed player, uint8 guess, uint8 answer, bool won);

    function GuessTheRandomNumberChallenge() public payable {
        require(msg.value == 1 ether);
        owner = msg.sender;
    }

    // Flag-based completion (balance equality can be manipulated via forced ether).
    function isComplete() public view returns (bool) {
        return solved;
    }

    // Step 1: commit a guess. The answer is derived from a FUTURE block hash,
    // so it cannot be read from storage or recomputed by an attacker in the
    // same transaction/block.
    function guess(uint8 n) public payable {
        require(!solved);
        require(msg.value == 1 ether);

        Guess storage prev = guesses[msg.sender];
        if (prev.active) {
            // Previous guess must be resolvable; otherwise its stake would be lost.
            require(block.number > prev.settlementBlock);
            _settle(msg.sender);
            // Settling may have ended the game; if so, the new stake is not accepted.
            require(!solved);
        }

        uint256 target = block.number + 1;
        guesses[msg.sender] = Guess({
            number: n,
            settlementBlock: target,
            active: true
        });
        pendingStakes += msg.value;

        emit GuessCommitted(msg.sender, n, target);
    }

    // Step 2: after the target block has been mined, settle the guess.
    function settle() public {
        Guess storage g = guesses[msg.sender];
        require(g.active);
        require(block.number > g.settlementBlock);
        _settle(msg.sender);
    }

    function _settle(address player) internal {
        Guess storage g = guesses[player];

        uint8 playerGuess = g.number;
        uint256 target = g.settlementBlock;

        // Effects before interactions
        g.active = false;
        pendingStakes -= 1 ether;

        // If the game was already won by someone else, return this stake.
        if (solved) {
            emit GuessSettled(player, playerGuess, 0, false);
            player.transfer(1 ether);
            return;
        }

        // blockhash is only available for the 256 most recent blocks; after that
        // it returns 0 (predictable). Forfeit instead of refunding, so a losing
        // player cannot wait out the window to get a free retry.
        if (block.number - target > 256) {
            emit GuessSettled(player, playerGuess, 0, false);
            return;
        }

        bytes32 hash = block.blockhash(target);
        require(hash != bytes32(0));

        uint8 answer = uint8(keccak256(hash, player));
        bool won = (playerGuess == answer);

        emit GuessSettled(player, playerGuess, answer, won);

        if (won) {
            solved = true;
            // Pay everything except stakes still owed to other pending players
            // (at least the 1 ether prize + the winner's own 1 ether stake = 2 ether).
            uint256 prize = address(this).balance - pendingStakes;
            player.transfer(prize);
        }
    }
}