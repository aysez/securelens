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

    struct Entry {
        address player;
        uint blockNumber;
    }

    Entry[] private entries;
    uint private nextEntryIndex;

    // Fallback pull-payment balances if a direct send fails.
    mapping(address => uint) public pendingWithdrawals;

    // Lottery constructor sets bank account from the smart-contract owner.
    function EtherLotto() public {
        bank = msg.sender;
    }

    // Public function for playing lottery. Each time this function
    // is invoked, the sender's ticket is queued and resolved using
    // a future block hash rather than block.timestamp.
    function play() public payable {
        // Participants must spend some fixed ether before playing lottery.
        require(msg.value == TICKET_AMOUNT);

        // Settle any previous plays whose block hash is now available.
        _settlePending();

        // Increase pot for the current participant and queue for settlement
        // in a subsequent block.
        pot += msg.value;
        entries.push(Entry(msg.sender, block.number));
    }

    // Allows anyone to settle pending plays once their block hash is available.
    function settle() public {
        _settlePending();
    }

    // Pull-payment withdrawal in case a direct payout transfer failed.
    function withdraw() public {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);
        pendingWithdrawals[msg.sender] = 0;
        msg.sender.transfer(amount);
    }

    function _settlePending() internal {
        while (
            nextEntryIndex < entries.length &&
            entries[nextEntryIndex].blockNumber < block.number
        ) {
            Entry memory entry = entries[nextEntryIndex];
            nextEntryIndex++;

            bytes32 bh = blockhash(entry.blockNumber);
            if (bh == bytes32(0)) {
                bh = blockhash(block.number - 1);
            }

            uint random = uint(
                keccak256(abi.encodePacked(bh, entry.player, nextEntryIndex))
            ) % 2;

            // Distribution: 50% of participants will be winners.
            if (random == 0 && pot >= FEE_AMOUNT) {
                uint payout = pot - FEE_AMOUNT;
                pot = 0;

                if (!bank.send(FEE_AMOUNT)) {
                    pendingWithdrawals[bank] += FEE_AMOUNT;
                }

                if (payout > 0 && !entry.player.send(payout)) {
                    pendingWithdrawals[entry.player] += payout;
                }
            }
        }
    }
}