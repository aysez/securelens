pragma solidity ^0.4.16;

contract Ethraffle_v4b {
    struct Contestant {
        address addr;
        uint raffleId;
    }

    event RaffleResult(
        uint raffleId,
        uint winningNumber,
        address winningAddress,
        uint drawBlock,
        bytes32 randHash
    );

    event TicketPurchase(uint raffleId, address contestant, uint number);
    event TicketRefund(uint raffleId, address contestant, uint number);
    event DrawScheduled(uint raffleId, uint drawBlock);
    event Withdrawal(address recipient, uint amount);

    uint public constant prize = 2.5 ether;
    uint public constant fee = 0.03 ether;
    uint public constant totalTickets = 50;
    uint public constant pricePerTicket = (prize + fee) / totalTickets;
    address feeAddress;

    bool public paused = false;
    uint public raffleId = 1;
    uint public blockNumber = block.number;
    uint nextTicket = 0;
    mapping (uint => Contestant) contestants;
    uint[] gaps;

    // Block whose hash decides the winner (0 = no draw pending)
    uint public drawBlock = 0;

    // Pull-payment balances
    mapping (address => uint) public pendingWithdrawals;
    uint public totalPending = 0;

    function Ethraffle_v4b() public {
        feeAddress = msg.sender;
    }

    function () payable public {
        buyTickets();
    }

    function buyTickets() payable public {
        // No purchases while paused or while a draw is pending
        require(!paused);
        require(drawBlock == 0);

        uint moneySent = msg.value;

        while (moneySent >= pricePerTicket && nextTicket < totalTickets) {
            uint currTicket = 0;
            if (gaps.length > 0) {
                currTicket = gaps[gaps.length - 1];
                gaps.length--;
            } else {
                currTicket = nextTicket++;
            }

            contestants[currTicket] = Contestant(msg.sender, raffleId);
            TicketPurchase(raffleId, msg.sender, currTicket);
            moneySent -= pricePerTicket;
        }

        // Raffle full: commit to a FUTURE block instead of drawing now
        if (nextTicket == totalTickets && gaps.length == 0) {
            drawBlock = block.number + 1;
            DrawScheduled(raffleId, drawBlock);
        }

        if (moneySent > 0) {
            msg.sender.transfer(moneySent);
        }
    }

    // Anyone can trigger the draw once the committed block has been mined
    function drawWinner() public {
        require(drawBlock != 0);
        require(block.number > drawBlock);

        // blockhash is only available for the last 256 blocks; reschedule if expired
        if (block.number - drawBlock > 255) {
            drawBlock = block.number + 1;
            DrawScheduled(raffleId, drawBlock);
            return;
        }

        bytes32 randHash = keccak256(block.blockhash(drawBlock), raffleId, this);
        uint winningNumber = uint(randHash) % totalTickets;
        address winningAddress = contestants[winningNumber].addr;

        RaffleResult(raffleId, winningNumber, winningAddress, drawBlock, randHash);

        // Effects before any value movement
        raffleId++;
        nextTicket = 0;
        gaps.length = 0;
        blockNumber = block.number;
        drawBlock = 0;

        // Pull payments: a reverting recipient cannot block the raffle
        pendingWithdrawals[winningAddress] += prize;
        pendingWithdrawals[feeAddress] += fee;
        totalPending += prize + fee;
    }

    function getRefund() public {
        // No backing out once the raffle is full and the draw is pending
        require(drawBlock == 0);

        uint refund = 0;
        for (uint i = 0; i < totalTickets; i++) {
            if (msg.sender == contestants[i].addr && raffleId == contestants[i].raffleId) {
                refund += pricePerTicket;
                contestants[i] = Contestant(address(0), 0);
                gaps.push(i);
                TicketRefund(raffleId, msg.sender, i);
            }
        }

        if (refund > 0) {
            msg.sender.transfer(refund);
        }
    }

    function endRaffle() public {
        require(msg.sender == feeAddress);
        paused = true;

        for (uint i = 0; i < totalTickets; i++) {
            if (raffleId == contestants[i].raffleId) {
                address c = contestants[i].addr;
                contestants[i] = Contestant(address(0), 0);
                pendingWithdrawals[c] += pricePerTicket;
                totalPending += pricePerTicket;
                TicketRefund(raffleId, c, i);
            }
        }

        RaffleResult(raffleId, totalTickets, address(0), 0, 0);
        raffleId++;
        nextTicket = 0;
        blockNumber = block.number;
        gaps.length = 0;
        drawBlock = 0;
    }

    function withdraw() public {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);
        pendingWithdrawals[msg.sender] = 0;
        totalPending -= amount;
        Withdrawal(msg.sender, amount);
        msg.sender.transfer(amount);
    }

    function togglePause() public {
        require(msg.sender == feeAddress);
        paused = !paused;
    }

    function kill() public {
        require(msg.sender == feeAddress);
        // Owner cannot destroy the contract while user funds are outstanding
        require(paused && nextTicket == 0 && drawBlock == 0 && totalPending == 0);
        selfdestruct(feeAddress);
    }
}