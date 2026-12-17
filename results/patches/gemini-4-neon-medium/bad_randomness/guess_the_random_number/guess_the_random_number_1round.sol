pragma solidity ^0.4.21;

contract GuessTheRandomNumberChallenge {
    address public owner;
    bytes32 private answerHash;

    address public player;
    uint8 public playerGuess;
    bool public hasGuessed;
    bool public completed;
    address public winner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    // Pass keccak256(answer, salt) computed off-chain using a secure random generator
    function GuessTheRandomNumberChallenge(bytes32 _answerHash) public payable {
        require(msg.value == 1 ether);
        require(_answerHash != bytes32(0));

        owner = msg.sender;
        answerHash = _answerHash;
    }

    function isComplete() public view returns (bool) {
        return completed;
    }

    function guess(uint8 n) public payable {
        require(!completed);
        require(!hasGuessed);
        require(msg.value == 1 ether);

        player = msg.sender;
        playerGuess = n;
        hasGuessed = true;
    }

    function reveal(uint8 _answer, bytes32 _salt) public onlyOwner {
        require(!completed);
        require(hasGuessed);
        require(keccak256(_answer, _salt) == answerHash);

        completed = true;
        if (playerGuess == _answer) {
            winner = player;
        } else {
            winner = owner;
        }
    }

    function withdraw() public {
        require(completed);
        require(msg.sender == winner);

        uint256 payout = 2 ether;
        require(address(this).balance >= payout);

        winner = address(0);
        msg.sender.transfer(payout);
    }
}