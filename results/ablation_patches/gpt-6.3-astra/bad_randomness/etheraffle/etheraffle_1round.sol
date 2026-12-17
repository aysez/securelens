pragma solidity ^0.8.24;

import {VRFConsumerBaseV2Plus} from
    "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";

import {VRFV2PlusClient} from
    "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

contract Ethraffle_v4b is VRFConsumerBaseV2Plus {
    struct Contestant {
        address addr;
        uint256 raffleId;
    }

    event RaffleResult(
        uint256 indexed raffleId,
        uint256 winningNumber,
        address indexed winningAddress,
        uint256 randomWord
    );

    event TicketPurchase(
        uint256 indexed raffleId,
        address indexed contestant,
        uint256 number
    );

    event TicketRefund(
        uint256 indexed raffleId,
        address indexed contestant,
        uint256 number
    );

    event RandomnessRequested(
        uint256 indexed raffleId,
        uint256 indexed requestId
    );

    event RaffleCancelled(uint256 indexed raffleId);

    event Withdrawal(address indexed account, uint256 amount);

    uint256 public constant prize = 2.5 ether;
    uint256 public constant fee = 0.03 ether;
    uint256 public constant totalTickets = 50;

    uint256 public constant pricePerTicket =
        (prize + fee) / totalTickets;

    address public immutable feeAddress;

    uint256 public immutable subscriptionId;
    bytes32 public immutable keyHash;

    address private immutable trustedCoordinator;

    uint32 private constant CALLBACK_GAS_LIMIT = 300000;
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant NUM_WORDS = 1;

    bool public paused;
    bool public drawPending;

    uint256 public raffleId = 1;
    uint256 public blockNumber = block.number;
    uint256 public nextTicket;
    uint256 public pendingRequestId;

    mapping(uint256 => Contestant) public contestants;
    mapping(address => uint256) public pendingWithdrawals;

    uint256[] private gaps;

    bool private locked;

    modifier nonReentrant() {
        require(!locked, "Reentrant call");
        locked = true;
        _;
        locked = false;
    }

    modifier onlyFeeAddress() {
        require(msg.sender == feeAddress, "Unauthorized");
        _;
    }

    constructor(
        address vrfCoordinator,
        uint256 _subscriptionId,
        bytes32 _keyHash
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        require(vrfCoordinator != address(0), "Invalid coordinator");

        feeAddress = msg.sender;
        trustedCoordinator = vrfCoordinator;
        subscriptionId = _subscriptionId;
        keyHash = _keyHash;
    }

    receive() external payable {
        buyTickets();
    }

    function buyTickets() public payable nonReentrant {
        // Ticket ownership must remain fixed during a pending draw.
        require(!drawPending, "Draw pending");

        // Preserve the original behavior for paused purchases
        // and payments too small to purchase a ticket.
        if (paused || msg.value < pricePerTicket) {
            refundPayment(msg.sender, msg.value);
            return;
        }

        uint256 moneySent = msg.value;

        while (
            moneySent >= pricePerTicket &&
            (gaps.length > 0 || nextTicket < totalTickets)
        ) {
            uint256 currTicket;

            if (gaps.length > 0) {
                currTicket = gaps[gaps.length - 1];
                gaps.pop();
            } else {
                currTicket = nextTicket++;
            }

            contestants[currTicket] = Contestant(
                msg.sender,
                raffleId
            );

            emit TicketPurchase(
                raffleId,
                msg.sender,
                currTicket
            );

            moneySent -= pricePerTicket;
        }

        // Freeze the completed raffle before returning excess funds.
        if (nextTicket == totalTickets && gaps.length == 0) {
            requestWinner();
        }

        if (moneySent > 0) {
            refundPayment(msg.sender, moneySent);
        }
    }

    function requestWinner() private {
        require(!drawPending, "Draw already requested");

        // Prevent a replacement coordinator from supplying
        // arbitrary randomness.
        require(
            address(s_vrfCoordinator) == trustedCoordinator,
            "Untrusted coordinator"
        );

        drawPending = true;

        pendingRequestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: keyHash,
                subId: subscriptionId,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: CALLBACK_GAS_LIMIT,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({
                        nativePayment: false
                    })
                )
            })
        );

        emit RandomnessRequested(raffleId, pendingRequestId);
    }

    function fulfillRandomWords(
        uint256 requestId,
        uint256[] calldata randomWords
    ) internal override {
        // VRFConsumerBaseV2Plus authenticates the current
        // coordinator. Also bind fulfillment to the original
        // trusted coordinator.
        if (
            msg.sender != trustedCoordinator ||
            !drawPending ||
            requestId != pendingRequestId ||
            randomWords.length == 0
        ) {
            return;
        }

        // Winner selection depends exclusively on the VRF output.
        uint256 winningNumber = randomWords[0] % totalTickets;

        address winningAddress =
            contestants[winningNumber].addr;

        uint256 completedRaffleId = raffleId;

        // Complete the draw exactly once.
        drawPending = false;
        pendingRequestId = 0;

        raffleId++;
        nextTicket = 0;

        // Retained for public compatibility and bookkeeping only.
        blockNumber = block.number;

        delete gaps;

        // Avoid external calls during VRF fulfillment.
        pendingWithdrawals[winningAddress] += prize;
        pendingWithdrawals[feeAddress] += fee;

        emit RaffleResult(
            completedRaffleId,
            winningNumber,
            winningAddress,
            randomWords[0]
        );
    }

    function getRefund() external nonReentrant {
        require(!drawPending, "Draw pending");

        uint256 refund;

        for (uint256 i = 0; i < totalTickets; i++) {
            Contestant storage contestant = contestants[i];

            if (
                contestant.addr == msg.sender &&
                contestant.raffleId == raffleId
            ) {
                refund += pricePerTicket;

                delete contestants[i];
                gaps.push(i);

                emit TicketRefund(raffleId, msg.sender, i);
            }
        }

        // Preserve the original no-op behavior when the caller
        // has no refundable tickets.
        if (refund > 0) {
            refundPayment(msg.sender, refund);
        }
    }

    function endRaffle() external onlyFeeAddress nonReentrant {
        // A pending draw cannot be cancelled after randomness
        // has been requested.
        require(!drawPending, "Draw pending");

        paused = true;

        for (uint256 i = 0; i < totalTickets; i++) {
            Contestant storage contestant = contestants[i];

            if (contestant.raffleId == raffleId) {
                address account = contestant.addr;

                pendingWithdrawals[account] += pricePerTicket;

                emit TicketRefund(raffleId, account, i);

                delete contestants[i];
            }
        }

        emit RaffleCancelled(raffleId);

        raffleId++;
        nextTicket = 0;
        blockNumber = block.number;

        delete gaps;
    }

    function togglePause() external onlyFeeAddress {
        paused = !paused;
    }

    function withdraw() external nonReentrant {
        uint256 amount = pendingWithdrawals[msg.sender];

        require(amount > 0, "Nothing to withdraw");

        pendingWithdrawals[msg.sender] = 0;

        (bool success, ) = payable(msg.sender).call{
            value: amount
        }("");

        require(success, "Withdrawal failed");

        emit Withdrawal(msg.sender, amount);
    }

    // Return ordinary refunds immediately when possible.
    // If the recipient rejects Ether, preserve its withdrawal credit.
    function refundPayment(
        address account,
        uint256 amount
    ) private {
        if (amount == 0) {
            return;
        }

        (bool success, ) = payable(account).call{
            value: amount,
            gas: 30000
        }("");

        if (!success) {
            pendingWithdrawals[account] += amount;
        }
    }
}