pragma solidity ^0.8.24;

interface IRandomnessProvider {
    function requestRandomness() external returns (uint256 requestId);
}

contract CryptoRoulette {
    uint256 public lastPlayed;
    uint256 public constant betPrice = 0.1 ether;

    address public immutable ownerAddr;
    IRandomnessProvider public immutable randomnessProvider;

    bool public gamePending;
    bool public closed;

    uint256 public pendingRequestId;
    uint256 public totalReserved;

    bool private requestingRandomness;

    struct Game {
        address player;
        uint256 number;
    }

    Game[] public gamesPlayed;
    mapping(address => uint256) public winnings;

    event GamePlayed(address indexed player, uint256 number);

    event GameResolved(
        address indexed player,
        uint256 winningNumber,
        uint256 prize
    );

    constructor(address provider) {
        require(provider.code.length > 0, "Invalid provider");

        ownerAddr = msg.sender;
        randomnessProvider = IRandomnessProvider(provider);
        lastPlayed = block.timestamp;
    }

    function play(uint256 number) external payable {
        require(!closed, "Game closed");
        require(!gamePending, "Game pending");
        require(msg.value >= betPrice, "Invalid bet");
        require(number >= 1 && number <= 20, "Invalid number");

        // Explicit memory allocation prevents storage corruption.
        Game memory game = Game({
            player: msg.sender,
            number: number
        });

        gamesPlayed.push(game);

        gamePending = true;
        lastPlayed = block.timestamp;

        // Prevent fulfillment before the request ID is recorded.
        requestingRandomness = true;
        pendingRequestId = randomnessProvider.requestRandomness();
        requestingRandomness = false;

        emit GamePlayed(msg.sender, number);
    }

    function fulfillRandomness(
        uint256 requestId,
        uint256 randomWord
    ) external {
        require(
            msg.sender == address(randomnessProvider),
            "Unauthorized provider"
        );
        require(gamePending, "No pending game");
        require(!requestingRandomness, "Request in progress");
        require(requestId == pendingRequestId, "Invalid request");

        Game memory game = gamesPlayed[gamesPlayed.length - 1];

        uint256 winningNumber = (randomWord % 20) + 1;

        gamePending = false;
        delete pendingRequestId;

        uint256 prize;

        if (game.number == winningNumber) {
            prize = address(this).balance - totalReserved;
            winnings[game.player] += prize;
            totalReserved += prize;
        }

        emit GameResolved(game.player, winningNumber, prize);
    }

    function withdrawWinnings() external {
        uint256 amount = winnings[msg.sender];
        require(amount > 0, "No winnings");

        // Update accounting before transferring funds.
        winnings[msg.sender] = 0;
        totalReserved -= amount;

        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Transfer failed");
    }

    function kill() external {
        require(msg.sender == ownerAddr, "Unauthorized");
        require(!closed, "Already closed");
        require(!gamePending, "Game pending");
        require(
            block.timestamp > lastPlayed + 1 days,
            "Game recently played"
        );

        closed = true;

        // Preserve outstanding winnings for their recipients.
        uint256 available = address(this).balance - totalReserved;

        (bool success, ) = payable(ownerAddr).call{value: available}("");
        require(success, "Transfer failed");
    }

    receive() external payable {
        require(!closed, "Game closed");
    }
}