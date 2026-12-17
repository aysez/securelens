pragma solidity ^0.4.15;

/// @title Ethereum Lottery Game.

contract EtherLotto {

    // Amount of ether needed for participating in the lottery.
    uint constant TICKET_AMOUNT = 10;

    // Fixed amount fee for each lottery game.
    uint constant FEE_AMOUNT = 1;

    // Address where fee is sent.
    address public bank;

    // Public jackpot that each participant can win (minus fee).
    uint public pot;

    // Internal nonce to prevent identical hashes across calls.
    uint private nonce;

    // Lottery constructor sets bank account from the smart-contract owner.
    function EtherLotto() public {
        bank = msg.sender;
    }

    // Public function for playing lottery. Each time this function
    // is invoked, the sender has an opportunity for winning pot.
    function play() public payable {

        // Participants must spend some fixed ether before playing lottery.
        require(msg.value == TICKET_AMOUNT);

        // Prevent contract-based prediction and revert-on-loss attacks.
        require(msg.sender == tx.origin);

        // Increase pot for each participant.
        pot += msg.value;

        // Advance nonce and derive randomness without block.timestamp.
        nonce++;
        uint random = uint(keccak256(block.blockhash(block.number - 1), block.number, msg.sender, nonce)) % 2;

        // Distribution: 50% of participants will be winners.
        if (random == 0) {
            uint payout = pot - FEE_AMOUNT;

            // Restart jackpot before external transfers.
            pot = 0;

            // Send fee to bank account.
            bank.transfer(FEE_AMOUNT);

            // Send jackpot to winner.
            msg.sender.transfer(payout);
        }
    }

}