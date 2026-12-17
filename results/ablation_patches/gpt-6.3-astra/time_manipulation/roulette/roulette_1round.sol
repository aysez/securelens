pragma solidity ^0.4.25;

contract Roulette {
    address public randomnessProvider;
    address public pendingPlayer;
    uint256 public requestId;
    uint256 public reservedWinnings;

    mapping(address => uint256) public winnings;

    uint256 private lastBetBlock;

    event RandomnessRequested(uint256 indexed id, address indexed player);
    event SpinResult(address indexed player, bool won, uint256 prize);
    event Withdrawal(address indexed player, uint256 amount);

    constructor(address _randomnessProvider) public payable {
        require(_randomnessProvider != address(0));
        randomnessProvider = _randomnessProvider;
    }

    function () external payable {
        require(msg.value == 10 ether);
        require(pendingPlayer == address(0));
        require(requestId < uint256(-1));

        // Preserve the original one-bet-per-block restriction.
        require(requestId == 0 || block.number != lastBetBlock);

        lastBetBlock = block.number;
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

        // Approximately 1-in-15 probability of winning.
        bool won = _randomNumber < uint256(-1) / 15;

        if (won) {
            // Exclude winnings already owed to other players.
            prize = address(this).balance - reservedWinnings;

            winnings[player] += prize;
            reservedWinnings += prize;
        }

        emit SpinResult(player, won, prize);
    }

    function withdraw() external {
        uint256 amount = winnings[msg.sender];
        require(amount > 0);

        // Checks-Effects-Interactions pattern.
        winnings[msg.sender] = 0;
        reservedWinnings -= amount;

        msg.sender.transfer(amount);

        emit Withdrawal(msg.sender, amount);
    }
}