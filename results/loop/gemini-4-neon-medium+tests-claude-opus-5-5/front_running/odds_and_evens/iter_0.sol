pragma solidity ^0.4.2;

contract OddsAndEvens {

    struct Player {
        address addr;
        bytes32 commitment;
        uint number;
        bool revealed;
    }

    Player[2] private players;
    uint8 public tot;
    uint8 public revealedCount;
    uint public revealDeadline;

    address private owner;
    uint private ownerProfit;
    mapping(address => uint) public pendingWithdrawals;

    function OddsAndEvens() {
        owner = msg.sender;
    }

    // Commit phase: submit sha3(number, secret) with 1 ether
    function commit(bytes32 commitment) payable {
        if (msg.value != 1 ether) throw;
        if (tot >= 2) throw;
        if (commitment == 0) throw;
        if (tot == 1 && players[0].addr == msg.sender) throw;

        players[tot] = Player(msg.sender, commitment, 0, false);
        tot++;

        if (tot == 2) {
            revealDeadline = block.number + 100;
        }
    }

    // Reveal phase: reveal the committed number and secret
    function reveal(uint number, bytes32 secret) {
        if (tot != 2) throw;

        uint8 playerIndex;
        if (msg.sender == players[0].addr) {
            playerIndex = 0;
        } else if (msg.sender == players[1].addr) {
            playerIndex = 1;
        } else {
            throw;
        }

        if (players[playerIndex].revealed) throw;
        if (sha3(number, secret) != players[playerIndex].commitment) throw;

        players[playerIndex].number = number;
        players[playerIndex].revealed = true;
        revealedCount++;

        if (revealedCount == 2) {
            andTheWinnerIs();
        }
    }

    function andTheWinnerIs() private {
        address winner;
        if ((players[0].number % 2) == (players[1].number % 2)) {
            winner = players[0].addr;
        } else {
            winner = players[1].addr;
        }

        pendingWithdrawals[winner] += 1800 finney;
        ownerProfit += 200 finney;

        delete players;
        tot = 0;
        revealedCount = 0;
        revealDeadline = 0;
    }

    // Fallback if one or both players fail to reveal before the deadline
    function claimTimeout() {
        if (tot != 2 || block.number <= revealDeadline) throw;

        if (players[0].revealed && !players[1].revealed) {
            pendingWithdrawals[players[0].addr] += 1800 finney;
            ownerProfit += 200 finney;
        } else if (players[1].revealed && !players[0].revealed) {
            pendingWithdrawals[players[1].addr] += 1800 finney;
            ownerProfit += 200 finney;
        } else {
            pendingWithdrawals[players[0].addr] += 1 ether;
            pendingWithdrawals[players[1].addr] += 1 ether;
        }

        delete players;
        tot = 0;
        revealedCount = 0;
        revealDeadline = 0;
    }

    // Pull-pattern withdrawal for players
    function withdraw() {
        uint amount = pendingWithdrawals[msg.sender];
        if (amount == 0) throw;

        pendingWithdrawals[msg.sender] = 0;
        if (!msg.sender.send(amount)) throw;
    }

    function getProfit() {
        if (msg.sender != owner) throw;
        uint amount = ownerProfit;
        if (amount == 0) throw;

        ownerProfit = 0;
        if (!owner.send(amount)) throw;
    }
}