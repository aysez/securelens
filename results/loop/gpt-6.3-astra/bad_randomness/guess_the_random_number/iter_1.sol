pragma solidity ^0.4.21;

contract GuessTheRandomNumberChallenge {
    address private player;
    uint8 private playerGuess;
    uint256 private drawBlock;
    bool private pending;

    function GuessTheRandomNumberChallenge() public payable {
        require(msg.value == 1 ether);
    }

    function isComplete() public view returns (bool) {
        return address(this).balance == 0;
    }

    function guess(uint8 n) public payable {
        require(msg.value == 1 ether);
        require(!pending);
        require(address(this).balance >= 2 ether);

        player = msg.sender;
        playerGuess = n;
        drawBlock = block.number + 1;
        pending = true;
    }

    function resolve() public {
        require(pending);
        require(block.number > drawBlock);

        address currentPlayer = player;
        uint8 currentGuess = playerGuess;
        uint256 targetBlock = drawBlock;

        pending = false;
        delete player;
        delete playerGuess;
        delete drawBlock;

        // Refund the entry if the block hash has expired.
        if (block.number > targetBlock + 256) {
            currentPlayer.transfer(1 ether);
            return;
        }

        bytes32 drawHash = block.blockhash(targetBlock);
        require(drawHash != bytes32(0));

        uint8 answer = uint8(keccak256(
            drawHash,
            address(this),
            currentPlayer
        ));

        if (currentGuess == answer) {
            currentPlayer.transfer(2 ether);
        }
    }
}