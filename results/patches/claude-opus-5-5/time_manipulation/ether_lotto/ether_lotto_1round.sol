pragma solidity ^0.4.15;

contract EtherLotto {

    uint constant TICKET_AMOUNT = 10;
    uint constant FEE_AMOUNT = 1;
    uint constant REVEAL_WINDOW = 250;   // must be < 256 (blockhash limit)

    address public bank;
    uint public pot;

    struct Ticket {
        bytes32 commitment;
        uint commitBlock;
    }

    mapping(address => Ticket) public tickets;
    mapping(address => uint) public pendingWithdrawals;

    event Committed(address indexed player, uint commitBlock);
    event Played(address indexed player, bool won, uint payout);
    event Withdrawn(address indexed to, uint amount);

    function EtherLotto() public {
        bank = msg.sender;
    }

    /// Step 1: buy a ticket by committing keccak256(secret, msg.sender).
    function commit(bytes32 _commitment) public payable {
        require(msg.value == TICKET_AMOUNT);
        require(_commitment != bytes32(0));
        require(tickets[msg.sender].commitBlock == 0); // one open ticket per player

        tickets[msg.sender] = Ticket(_commitment, block.number);
        pot += msg.value;

        Committed(msg.sender, block.number);
    }

    /// Step 2: reveal the secret in a later block (within REVEAL_WINDOW blocks).
    function reveal(bytes32 _secret) public {
        Ticket memory t = tickets[msg.sender];
        require(t.commitBlock != 0);
        require(block.number > t.commitBlock + 1);
        require(block.number <= t.commitBlock + REVEAL_WINDOW);
        require(keccak256(_secret, msg.sender) == t.commitment);

        delete tickets[msg.sender];

        // Entropy: player's secret (unknown to miners) + a block hash
        // that did not exist when the player committed.
        bytes32 entropy = keccak256(_secret, block.blockhash(t.commitBlock + 1));
        bool won = (uint(entropy) & 1) != 0;

        uint payout = 0;
        if (won && pot > FEE_AMOUNT) {
            payout = pot - FEE_AMOUNT;
            pot = 0;
            // Pull-payment: credit balances instead of pushing ETH.
            pendingWithdrawals[bank] += FEE_AMOUNT;
            pendingWithdrawals[msg.sender] += payout;
        }

        Played(msg.sender, won, payout);
    }

    /// Clears an expired, unrevealed ticket. The ticket money stays in the pot.
    function expire(address _player) public {
        Ticket memory t = tickets[_player];
        require(t.commitBlock != 0);
        require(block.number > t.commitBlock + REVEAL_WINDOW);
        delete tickets[_player];
    }

    /// Each recipient withdraws their own funds (checks-effects-interactions).
    function withdraw() public {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);

        pendingWithdrawals[msg.sender] = 0;
        msg.sender.transfer(amount);

        Withdrawn(msg.sender, amount);
    }
}