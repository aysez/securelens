pragma solidity ^0.8.24;

import "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract EtherLotto is VRFConsumerBaseV2Plus, ReentrancyGuard {
    uint256 public constant TICKET_AMOUNT = 10 wei;
    uint256 public constant FEE_AMOUNT = 1 wei;

    address public immutable bank;
    uint256 public pot;

    uint256 public immutable subscriptionId;
    bytes32 public immutable keyHash;

    uint32 private constant CALLBACK_GAS_LIMIT = 200000;
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant NUM_WORDS = 1;

    mapping(address => uint256) public balances;

    address public currentPlayer;
    uint256 public pendingRequestId;
    bool public drawPending;

    event TicketPurchased(address indexed player, uint256 requestId);
    event Winner(address indexed player, uint256 amount);
    event Withdrawal(address indexed account, uint256 amount);

    constructor(
        address vrfCoordinator,
        uint256 _subscriptionId,
        bytes32 _keyHash
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        bank = msg.sender;
        subscriptionId = _subscriptionId;
        keyHash = _keyHash;
    }

    function play() external payable nonReentrant {
        require(msg.value == TICKET_AMOUNT, "Invalid ticket amount");
        require(!drawPending, "Draw already pending");

        pot += msg.value;
        currentPlayer = msg.sender;
        drawPending = true;

        uint256 requestId = s_vrfCoordinator.requestRandomWords(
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

        pendingRequestId = requestId;

        emit TicketPurchased(msg.sender, requestId);
    }

    function fulfillRandomWords(
        uint256 requestId,
        uint256[] calldata randomWords
    ) internal override {
        // Ignore stale, duplicate, or unrelated fulfillments.
        if (
            !drawPending ||
            requestId != pendingRequestId ||
            randomWords.length == 0
        ) {
            return;
        }

        address player = currentPlayer;

        // Finalize the pending draw before accounting for winnings.
        drawPending = false;
        currentPlayer = address(0);
        pendingRequestId = 0;

        // A uniformly distributed VRF word gives an exact 50% win chance.
        if (randomWords[0] < (uint256(1) << 255)) {
            uint256 prize = pot - FEE_AMOUNT;

            pot = 0;

            balances[bank] += FEE_AMOUNT;
            balances[player] += prize;

            emit Winner(player, prize);
        }
    }

    function withdraw() external nonReentrant {
        uint256 amount = balances[msg.sender];

        require(amount > 0, "Nothing to withdraw");

        balances[msg.sender] = 0;

        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Withdrawal failed");

        emit Withdrawal(msg.sender, amount);
    }
}