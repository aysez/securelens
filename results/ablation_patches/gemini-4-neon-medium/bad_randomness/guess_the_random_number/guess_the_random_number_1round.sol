pragma solidity ^0.4.21;

contract GuessTheRandomNumberChallenge {
    struct Guess {
        uint8 number;
        uint256 blockNumber;
        bool settled;
    }

    mapping(address => Guess[]) private guesses;
    mapping(address => uint256) private nextToSettle;

    function GuessTheRandomNumberChallenge() public payable {
        require(msg.value == 1 ether);
    }

    function isComplete() public view returns (bool) {
        return address(this).balance == 0;
    }

    function guess(uint8 n) public payable {
        require(msg.value == 1 ether);

        guesses[msg.sender].push(Guess({
            number: n,
            blockNumber: block.number,
            settled: false
        }));
    }

    function settle() public {
        Guess[] storage userGuesses = guesses[msg.sender];
        uint256 idx = nextToSettle[msg.sender];
        require(idx < userGuesses.length);

        Guess storage g = userGuesses[idx];
        require(!g.settled);
        require(block.number > g.blockNumber + 1);

        g.settled = true;
        nextToSettle[msg.sender] = idx + 1;

        bytes32 futureHash = block.blockhash(g.blockNumber + 1);
        if (futureHash == bytes32(0)) {
            return;
        }

        uint8 answer = uint8(keccak256(futureHash, msg.sender, g.blockNumber));
        if (g.number == answer && address(this).balance >= 2 ether) {
            msg.sender.transfer(2 ether);
        }
    }
}