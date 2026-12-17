pragma solidity ^0.8.20;

import {VRFConsumerBaseV2Plus} from
    "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";

import {VRFV2PlusClient} from
    "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

import {ReentrancyGuard} from
    "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract GuessTheRandomNumberChallenge is
    VRFConsumerBaseV2Plus,
    ReentrancyGuard
{
    uint256 public constant ENTRY_FEE = 1 ether;
    uint256 public constant PRIZE = 2 ether;

    uint256 public immutable subscriptionId;
    bytes32 public immutable keyHash;

    bool private completed;
    bool public requestPending;

    address public player;
    uint8 private playerGuess;
    uint256 public pendingRequestId;

    mapping(address => uint256) public winnings;

    event GuessSubmitted(
        address indexed player,
        uint256 indexed requestId
    );

    event GuessResolved(
        address indexed player,
        uint8 answer,
        bool won
    );

    event PrizeWithdrawn(
        address indexed winner,
        uint256 amount
    );

    constructor(
        address vrfCoordinator,
        uint256 _subscriptionId,
        bytes32 _keyHash
    )
        payable
        VRFConsumerBaseV2Plus(vrfCoordinator)
    {
        require(msg.value == ENTRY_FEE, "Send exactly 1 ether");
        require(vrfCoordinator != address(0), "Invalid coordinator");

        subscriptionId = _subscriptionId;
        keyHash = _keyHash;
    }

    function isComplete() external view returns (bool) {
        return completed;
    }

    function guess(uint8 n) external payable nonReentrant {
        require(!completed, "Challenge completed");
        require(!requestPending, "Guess already pending");
        require(msg.value == ENTRY_FEE, "Send exactly 1 ether");

        // Commit the player's guess before requesting randomness.
        player = msg.sender;
        playerGuess = n;
        requestPending = true;

        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: keyHash,
                subId: subscriptionId,
                requestConfirmations: 3,
                callbackGasLimit: 150000,
                numWords: 1,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({
                        nativePayment: false
                    })
                )
            })
        );

        pendingRequestId = requestId;

        emit GuessSubmitted(msg.sender, requestId);
    }

    function fulfillRandomWords(
        uint256 requestId,
        uint256[] calldata randomWords
    ) internal override {
        // Ignore stale, duplicate, or malformed fulfillments.
        if (
            !requestPending ||
            requestId != pendingRequestId ||
            randomWords.length == 0
        ) {
            return;
        }

        // A uniformly random 256-bit word yields a uniform uint8.
        uint8 answer = uint8(randomWords[0]);
        address currentPlayer = player;
        bool won = playerGuess == answer;

        requestPending = false;
        delete player;
        delete playerGuess;
        delete pendingRequestId;

        if (won) {
            completed = true;
            winnings[currentPlayer] = PRIZE;
        }

        emit GuessResolved(currentPlayer, answer, won);
    }

    function withdraw() external nonReentrant {
        uint256 amount = winnings[msg.sender];

        require(amount > 0, "No winnings available");

        winnings[msg.sender] = 0;

        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Withdrawal failed");

        emit PrizeWithdrawn(msg.sender, amount);
    }
}