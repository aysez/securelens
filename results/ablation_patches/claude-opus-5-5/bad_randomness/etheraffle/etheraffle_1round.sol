pragma solidity ^0.4.16;

contract Ethraffle_v4b {
    struct Contestant {
        address addr;
        uint raffleId;
    }

    // Original event signatures preserved
    event RaffleResult(
        uint raffleId,
        uint winningNumber,
        address winningAddress,
        address seed1,
        address seed2,
        uint seed3,
        bytes32 randHash
    );

    event TicketPurchase(
        uint raffleId,
        address contestant,
        uint number
    );

    event TicketRefund(
        uint raffleId,
        address contestant,
        uint number
    );

    // Additional informational events
    event DrawScheduled(uint raffleId, uint drawBlock);
    event Withdrawal(address recipient, uint amount);

    // Constants
    uint public constant prize = 2.5 ether;
    uint public constant fee = 0.03 ether;
    uint public constant totalTickets = 50;
    uint public constant pricePerTicket = (prize + fee) / totalTickets; // Make sure this divides evenly
    address feeAddress;

    // Other internal variables
    bool public paused = false;
    uint public raffleId = 1;
    uint public blockNumber = block.number; // informational only, never used for randomness
    uint nextTicket = 0;
    mapping (uint => Contestant) contestants;
    uint[] gaps;

    // Future block whose hash decides the winner (0 = no draw pending)
    uint public drawBlock = 0;

    // Fallback balances for recipients whose direct payment failed
    mapping (address => uint) public pendingWithdrawals;
    uint public totalPending = 0;

    // Initialization
    function Ethraffle_v4b() public {
        feeAddress = msg.sender;
    }

    // Call buyTickets() when receiving Ether outside a function
    function () payable public {
        buyTickets();
    }

    function buyTickets() payable public {
        // Settle a pending draw first if its committed block is available
        if (drawBlock != 0) {
            tryDraw();
        }

        // Same behaviour as original when paused; also refund while a draw is still pending
        if (paused || drawBlock != 0) {
            msg.sender.transfer(msg.value);
            return;
        }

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

        // All tickets sold: commit to a FUTURE block instead of drawing now
        if (nextTicket == totalTickets) {
            drawBlock = block.number + 1;
            DrawScheduled(raffleId, drawBlock);
        }

        // Send back leftover money
        if (moneySent > 0) {
            msg.sender.transfer(moneySent);
        }
    }

    // Anyone may finalize the draw once the committed block has been mined
    function drawWinner() public {
        require(drawBlock != 0 && block.number > drawBlock);
        tryDraw();
    }

    // Performs the draw if possible; returns true if a winner was chosen
    function tryDraw() private returns (bool) {
        if (drawBlock == 0 || block.number <= drawBlock) {
            return false;
        }

        bytes32 bh = block.blockhash(drawBlock);
        // blockhash only available for the last 256 blocks: reschedule to a new future block
        if (block.number - drawBlock > 256 || bh == bytes32(0)) {
            drawBlock = block.number + 1;
            DrawScheduled(raffleId, drawBlock);
            return false;
        }

        uint committedBlock = drawBlock;
        bytes32 randHash = keccak256(bh, raffleId, this);
        uint winningNumber = uint(randHash) % totalTickets;
        address winningAddress = contestants[winningNumber].addr;

        RaffleResult(raffleId, winningNumber, winningAddress, address(0), address(0), committedBlock, randHash);

        // Effects before interactions
        raffleId++;
        nextTicket = 0;
        gaps.length = 0;
        blockNumber = block.number;
        drawBlock = 0;

        // Distribute prize and fee (fallback to pull if a recipient rejects)
        pay(winningAddress, prize);
        pay(feeAddress, fee);
        return true;
    }

    function pay(address to, uint amount) private {
        if (!to.send(amount)) {
            pendingWithdrawals[to] += amount;
            totalPending += amount;
        }
    }

    // Get your money back before the raffle occurs
    function getRefund() public {
        // Once the raffle is full, tickets are locked until the draw completes
        if (drawBlock != 0) {
            tryDraw();
            if (drawBlock != 0) {
                return;
            }
        }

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

    // Refund everyone's money, start a new raffle, then pause it
    function endRaffle() public {
        if (msg.sender == feeAddress) {
            // If the outcome is already determined, settle it rather than cancel it
            if (drawBlock != 0) {
                tryDraw();
            }

            paused = true;

            for (uint i = 0; i < totalTickets; i++) {
                if (raffleId == contestants[i].raffleId) {
                    address c = contestants[i].addr;
                    contestants[i] = Contestant(address(0), 0);
                    TicketRefund(raffleId, c, i);
                    pay(c, pricePerTicket);
                }
            }

            RaffleResult(raffleId, totalTickets, address(0), address(0), address(0), 0, 0);
            raffleId++;
            nextTicket = 0;
            blockNumber = block.number;
            gaps.length = 0;
            drawBlock = 0;
        }
    }

    // Recover funds whose direct payment failed
    function withdraw() public {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);
        pendingWithdrawals[msg.sender] = 0;
        totalPending -= amount;
        Withdrawal(msg.sender, amount);
        msg.sender.transfer(amount);
    }

    function togglePause() public {
        if (msg.sender == feeAddress) {
            paused = !paused;
        }
    }

    function kill() public {
        // Owner cannot destroy the contract while user funds are held
        if (msg.sender == feeAddress && nextTicket == 0 && drawBlock == 0 && totalPending == 0) {
            selfdestruct(feeAddress);
        }
    }
}