pragma solidity ^0.4.15;

contract EtherLotto {
    uint constant TICKET_AMOUNT = 10;
    uint constant FEE_AMOUNT = 1;

    address public bank;
    uint public pot;

    struct Ticket {
        address player;
        uint drawBlock;
    }

    mapping(uint => Ticket) private tickets;
    uint private firstTicket;
    uint private nextTicket;

    function EtherLotto() public {
        bank = msg.sender;
    }

    function play() public payable {
        require(msg.value == TICKET_AMOUNT);

        settleTicket();

        tickets[nextTicket] = Ticket({
            player: msg.sender,
            drawBlock: block.number + 1
        });

        nextTicket++;
        pot += msg.value;
    }

    function settleTicket() private {
        if (firstTicket >= nextTicket) {
            return;
        }

        Ticket storage ticket = tickets[firstTicket];

        if (block.number <= ticket.drawBlock) {
            return;
        }

        bytes32 drawHash = block.blockhash(ticket.drawBlock);

        // Reschedule expired draws.
        if (drawHash == bytes32(0)) {
            ticket.drawBlock = block.number + 1;
            return;
        }

        address participant = ticket.player;
        uint ticketId = firstTicket;

        uint random = uint(keccak256(
            drawHash,
            participant,
            ticketId,
            address(this)
        )) % 2;

        delete tickets[ticketId];
        firstTicket++;

        if (random == 0) {
            uint reserved = (nextTicket - firstTicket)
                * TICKET_AMOUNT;

            uint prize = pot - reserved - FEE_AMOUNT;

            pot = reserved;

            bank.transfer(FEE_AMOUNT);
            participant.transfer(prize);
        }
    }
}