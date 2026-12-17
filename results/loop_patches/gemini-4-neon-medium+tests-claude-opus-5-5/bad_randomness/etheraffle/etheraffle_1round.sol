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
        bytes32 secret,
        bytes32 blockHash,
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

    uint public constant prize = 2.5 ether;
    uint public constant fee = 0.03 ether;
    uint public constant totalTickets = 50;
    uint public constant pricePerTicket = (prize + fee) / totalTickets;
    address feeAddress;

    bool public paused = false;
    bool public raffleClosed = false;
    uint public raffleId = 1;
    uint public blockNumber = block.number;
    uint public revealBlock = 0;
    bytes32 public secretCommitment = bytes32(0);

    uint nextTicket = 0;
    mapping (uint => Contestant) contestants;
    mapping (address => uint) public pendingWithdrawals;
    uint[] gaps;

    function Ethraffle_v4b() public {
        feeAddress = msg.sender;
    }

    function () payable public {
        buyTickets();
    }

    // Operator must commit keccak256(secret) before tickets can be sold for the round
    function commitSecret(bytes32 _commitment) public {
        require(msg.sender == feeAddress);
        require(!raffleClosed);
        require(secretCommitment == bytes32(0));
        require(_commitment != bytes32(0));

        secretCommitment = _commitment;
    }

    function buyTickets() payable public {
        require(!paused);
        require(!raffleClosed);
        require(secretCommitment != bytes32(0));

        uint moneySent = msg.value;

        while (moneySent >= pricePerTicket && (nextTicket < totalTickets || gaps.length > 0)) {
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

        if (nextTicket == totalTickets && gaps.length == 0) {
            raffleClosed = true;
            revealBlock = block.number + 1;
        }

        if (moneySent > 0) {
            msg.sender.transfer(moneySent);
        }
    }

    // Reveal the committed secret after revealBlock is mined to select the winner
    function revealWinner(bytes32 _secret) public {
        require(msg.sender == feeAddress);
        require(raffleClosed);
        require(block.number > revealBlock);
        require(block.number <= revealBlock + 256);
        require(keccak256(_secret) == secretCommitment);

        bytes32 targetBlockHash = block.blockhash(revealBlock);
        require(targetBlockHash != bytes32(0));

        bytes32 randHash = keccak256(_secret, targetBlockHash);
        uint winningNumber = uint(randHash) % totalTickets;
        address winningAddress = contestants[winningNumber].addr;

        RaffleResult(raffleId, winningNumber, winningAddress, _secret, targetBlockHash, randHash);

        raffleId++;
        nextTicket = 0;
        blockNumber = block.number;
        raffleClosed = false;
        revealBlock = 0;
        secretCommitment = bytes32(0);

        pendingWithdrawals[winningAddress] += prize;
        pendingWithdrawals[feeAddress] += fee;
    }

    // Allows anyone to cancel and credit refunds if the operator fails to reveal in time
    function cancelExpiredRaffle() public {
        require(raffleClosed);
        require(block.number > revealBlock + 256);

        refundAllAndReset();
    }

    function getRefund() public {
        require(!raffleClosed);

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
            pendingWithdrawals[msg.sender] += refund;
        }
    }

    function withdraw() public {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);
        pendingWithdrawals[msg.sender] = 0;
        msg.sender.transfer(amount);
    }

    function endRaffle() public {
        require(msg.sender == feeAddress);
        paused = true;
        refundAllAndReset();
    }

    function refundAllAndReset() private {
        for (uint i = 0; i < totalTickets; i++) {
            if (raffleId == contestants[i].raffleId) {
                address contestantAddr = contestants[i].addr;
                contestants[i] = Contestant(address(0), 0);
                pendingWithdrawals[contestantAddr] += pricePerTicket;
                TicketRefund(raffleId, contestantAddr, i);
            }
        }

        RaffleResult(raffleId, totalTickets, address(0), bytes32(0), bytes32(0), bytes32(0));
        raffleId++;
        nextTicket = 0;
        blockNumber = block.number;
        raffleClosed = false;
        revealBlock = 0;
        secretCommitment = bytes32(0);
        gaps.length = 0;
    }

    function togglePause() public {
        require(msg.sender == feeAddress);
        paused = !paused;
    }

    function kill() public {
        require(msg.sender == feeAddress);
        selfdestruct(feeAddress);
    }
}