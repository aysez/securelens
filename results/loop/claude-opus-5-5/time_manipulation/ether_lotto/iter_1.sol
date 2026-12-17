pragma solidity ^0.4.24;

/// @title Ethereum Lottery Game (fixed: no same-transaction, timestamp-based randomness).
contract EtherLotto {

    // Amount of ether needed for participating in the lottery.
    uint constant TICKET_AMOUNT = 10;

    // Fixed amount fee for each lottery game.
    uint constant FEE_AMOUNT = 1;

    // Address where fee is sent.
    address public bank;

    // Public jackpot that each participant can win (minus fee).
    uint public pot;

    // Block in which a player's open ticket was bought (0 = no open ticket).
    mapping(address => uint) public ticketBlock;

    // Pull-payment balances (winnings and bank fees).
    mapping(address => uint) public pendingWithdrawals;

    event TicketBought(address indexed player, uint blockNumber);
    event Played(address indexed player, bool won, uint payout);
    event Withdrawn(address indexed to, uint amount);

    // Lottery constructor sets bank account from the smart-contract owner.
    constructor() public {
        bank = msg.sender;
    }

    // Public function for playing lottery. Buys a ticket; the outcome is
    // decided by the hash of a FUTURE block, so it cannot be predicted or
    // selected within the calling transaction.
    function play() public payable {

        // Participants must spend some fixed ether before playing lottery.
        assert(msg.value == TICKET_AMOUNT);

        // Settle the caller's previous ticket first if it can be resolved.
        if (ticketBlock[msg.sender] != 0 && block.number > ticketBlock[msg.sender] + 1) {
            _settle(msg.sender);
        }

        // Increase pot for each participant.
        pot += msg.value;

        // Open a new ticket if the caller has none pending.
        if (ticketBlock[msg.sender] == 0) {
            ticketBlock[msg.sender] = block.number;
            emit TicketBought(msg.sender, block.number);
        }
    }

    // Resolve the caller's ticket once the deciding block hash is available.
    function claim() public {
        require(ticketBlock[msg.sender] != 0);
        require(block.number > ticketBlock[msg.sender] + 1);
        _settle(msg.sender);
    }

    function _settle(address player) internal {
        uint tb = ticketBlock[player];
        delete ticketBlock[player];

        // Hash of the block AFTER the ticket purchase: unknown at play() time.
        bytes32 h = blockhash(tb + 1);

        // Older than 256 blocks -> hash unavailable -> ticket lost.
        if (h == bytes32(0)) {
            emit Played(player, false, 0);
            return;
        }

        uint random = uint(keccak256(abi.encodePacked(h, player, tb))) % 2;

        uint payout = 0;
        // Distribution: 50% of participants will be winners.
        if (random == 0 && pot > FEE_AMOUNT) {
            payout = pot - FEE_AMOUNT;
            // Restart jackpot (effects before any interaction).
            pot = 0;
            pendingWithdrawals[bank] += FEE_AMOUNT;
            pendingWithdrawals[player] += payout;
        }

        emit Played(player, random == 0, payout);
    }

    // Each recipient withdraws their own funds (checks-effects-interactions).
    function withdraw() public {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);

        pendingWithdrawals[msg.sender] = 0;
        msg.sender.transfer(amount);

        emit Withdrawn(msg.sender, amount);
    }
}