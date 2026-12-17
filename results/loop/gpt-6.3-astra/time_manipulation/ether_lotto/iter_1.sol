pragma solidity ^0.4.15;

contract EtherLotto {

    uint constant TICKET_AMOUNT = 10;
    uint constant FEE_AMOUNT = 1;

    address public bank;
    uint public pot;

    address private pendingPlayer;
    uint private drawBlock;

    function EtherLotto() public {
        bank = msg.sender;
    }

    function play() public payable {
        require(msg.value == TICKET_AMOUNT);

        // Resolve the previous ticket using a block that was
        // unknown when that ticket was purchased.
        if (pendingPlayer != address(0)) {
            require(block.number > drawBlock);

            bytes32 drawHash = block.blockhash(drawBlock);

            // Expired block hashes must never determine a winner.
            if (drawHash != bytes32(0)) {
                uint random = uint(keccak256(
                    drawHash,
                    pendingPlayer,
                    drawBlock
                )) % 2;

                if (random == 0) {
                    address winner = pendingPlayer;
                    uint prize = pot - FEE_AMOUNT;

                    pot = 0;
                    pendingPlayer = address(0);
                    drawBlock = 0;

                    bank.transfer(FEE_AMOUNT);
                    winner.transfer(prize);
                }
            }
        }

        // Register the new ticket for a future draw.
        pot += msg.value;
        pendingPlayer = msg.sender;
        drawBlock = block.number + 1;
    }
}