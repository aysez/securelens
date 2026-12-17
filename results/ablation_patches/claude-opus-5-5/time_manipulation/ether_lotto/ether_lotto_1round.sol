pragma solidity ^0.4.15;

/// @title Ethereum Lottery Game (fixed: no timestamp-based randomness).
contract EtherLotto {

    // Amount of ether needed for participating in the lottery.
    uint constant TICKET_AMOUNT = 10;

    // Fixed amount fee for each lottery game.
    uint constant FEE_AMOUNT = 1;

    // Upper bound on settlements processed per call (gas safety).
    uint constant MAX_SETTLE_PER_CALL = 20;

    // Address where fee is credited.
    address public bank;

    // Public jackpot (includes tickets that are not yet settled).
    uint public pot;

    struct Ticket {
        address player;
        uint commitBlock;
    }

    // FIFO queue of unsettled tickets: indices [head, tail).
    mapping(uint => Ticket) public tickets;
    uint public head;
    uint public tail;

    // Pull-payment balances.
    mapping(address => uint) public pendingWithdrawals;

    event TicketBought(address indexed player, uint indexed ticketId, uint commitBlock);
    event Played(address indexed player, uint indexed ticketId, bool won, uint payout);
    event Withdrawn(address indexed to, uint amount);

    // Lottery constructor sets bank account from the smart-contract owner.
    function EtherLotto() public {
        bank = msg.sender;
    }

    // Public function for playing lottery. Same entry point and the same
    // precondition as the original. The outcome is decided by the hash of
    // a future block, so it cannot be predicted or chosen in this call.
    function play() public payable {

        // Participants must spend some fixed ether before playing lottery.
        assert(msg.value == TICKET_AMOUNT);

        // Resolve earlier tickets whose randomness is now available.
        _settle(MAX_SETTLE_PER_CALL);

        // Increase pot for each participant.
        pot += msg.value;

        tickets[tail] = Ticket(msg.sender, block.number);
        TicketBought(msg.sender, tail, block.number);
        tail++;
    }

    /// Anyone may trigger settlement of matured tickets.
    function settle() public {
        _settle(MAX_SETTLE_PER_CALL);
    }

    function _settle(uint maxCount) internal {
        uint n = 0;
        while (head < tail && n < maxCount) {
            Ticket storage t = tickets[head];
            uint target = t.commitBlock + 1;

            // The hash of the target block is not available yet. Later
            // tickets have later commit blocks, so stop here.
            if (block.number <= target) {
                break;
            }

            bool won = false;
            // blockhash only works for the last 256 blocks.
            // An expired ticket counts as a loss, so delaying settlement
            // can never be used to force a known outcome.
            if (block.number - target <= 256) {
                bytes32 h = block.blockhash(target);
                won = (uint(keccak256(h, t.player, head)) % 2) == 0;
            }

            // Money from tickets bought after this one stays in the pot.
            uint later = (tail - head - 1) * TICKET_AMOUNT;
            uint payout = 0;

            if (won) {
                uint prize = pot - later;            // >= TICKET_AMOUNT
                payout = prize - FEE_AMOUNT;
                pot = later;                         // restart jackpot
                pendingWithdrawals[bank] += FEE_AMOUNT;
                pendingWithdrawals[t.player] += payout;
            }

            Played(t.player, head, won, payout);

            delete tickets[head];
            head++;
            n++;
        }
    }

    /// Winners and the bank withdraw their funds (checks-effects-interactions).
    function withdraw() public {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);

        pendingWithdrawals[msg.sender] = 0;
        msg.sender.transfer(amount);

        Withdrawn(msg.sender, amount);
    }
}