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

        if (firstTicket < nextTicket) {
            Ticket storage ticket = tickets[firstTicket];

            if (block.number > ticket.drawBlock) {
                bytes32 drawHash = block.blockhash(ticket.drawBlock);

                if (drawHash == bytes32(0)) {
                    // Reschedule expired draws using a future block.
                    ticket.drawBlock = block.number + 1;
                } else {
                    address participant = ticket.player;

                    uint random = uint(keccak256(
                        drawHash,
                        participant,
                        firstTicket,
                        address(this)
                    )) % 2;

                    delete tickets[firstTicket];
                    firstTicket++;

                    if (random == 0) {
                        // Reserve the funds belonging to unresolved tickets.
                        uint reserved = (nextTicket - firstTicket)
                            * TICKET_AMOUNT;

                        uint prize = pot - reserved - FEE_AMOUNT;

                        pot = reserved;

                        bank.transfer(FEE_AMOUNT);
                        participant.transfer(prize);
                    }
                }
            }
        }

        tickets[nextTicket] = Ticket({
            player: msg.sender,
            drawBlock: block.number + 1
        });

        nextTicket++;
        pot += msg.value;
    }
}