pragma solidity ^0.4.25;

contract Roulette {
    uint256 public pastBlockTime;
    uint256 private lastBetBlock;

    address public randomnessProvider;
    address public pendingPlayer;
    uint256 public requestId;
    uint256 public reservedWinnings;

    mapping(address => uint256) public winnings;

    event RandomnessRequested(uint256 indexed id, address indexed player);
    event SpinResult(address indexed player, bool won, uint256 prize);
    event Withdrawal(address indexed player, uint256 amount);

    constructor() public payable {
        randomnessProvider = msg.sender;
    }

    function () external payable {
        require(msg.value == 10 ether);
        require(block.number != lastBetBlock);
        require(pendingPlayer == address(0));
        require(requestId < uint256(-1));

        lastBetBlock = block.number;

        // Informational only. Never used to determine outcomes.
        pastBlockTime = block.timestamp;

        pendingPlayer = msg.sender;
        requestId++;

        emit RandomnessRequested(requestId, msg.sender);
    }

    function fulfillRandomness(
        uint256 _requestId,
        uint256 _randomNumber
    ) external {
        require(msg.sender == randomnessProvider);
        require(pendingPlayer != address(0));
        require(_requestId == requestId);

        address player = pendingPlayer;
        pendingPlayer = address(0);

        uint256 prize = 0;

        // Outcome depends exclusively on provider-supplied randomness.
        bool won = _randomNumber < uint256(-1) / 15;

        if (won) {
            prize = address(this).balance - reservedWinnings;

            winnings[player] += prize;
            reservedWinnings += prize;
        }

        emit SpinResult(player, won, prize);
    }

    function withdraw() external {
        uint256 amount = winnings[msg.sender];
        require(amount > 0);

        winnings[msg.sender] = 0;
        reservedWinnings -= amount;

        msg.sender.transfer(amount);

        emit Withdrawal(msg.sender, amount);
    }
}