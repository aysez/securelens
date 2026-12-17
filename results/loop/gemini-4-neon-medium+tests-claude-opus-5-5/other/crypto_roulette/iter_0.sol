pragma solidity ^0.4.19;

contract CryptoRoulette {
    bytes32 public secretHash;
    uint256 public lastPlayed;
    uint256 public betPrice = 0.1 ether;
    address public ownerAddr;

    struct Game {
        address player;
        uint256 number;
        uint256 timestamp;
        bool resolved;
    }

    mapping(uint256 => Game) public gamesPlayed;
    uint256 public gamesCount;
    uint256 public activeGameId;
    bool public gameActive;

    mapping(address => uint256) public pendingWithdrawals;
    uint256 public totalPendingWithdrawals;

    function CryptoRoulette(bytes32 _initialSecretHash) public {
        require(_initialSecretHash != bytes32(0));
        ownerAddr = msg.sender;
        secretHash = _initialSecretHash;
        lastPlayed = now;
    }

    function play(uint256 number) public payable {
        require(!gameActive);
        require(secretHash != bytes32(0));
        require(msg.value >= betPrice && number >= 1 && number <= 10);

        Game memory game = Game({
            player: msg.sender,
            number: number,
            timestamp: now,
            resolved: false
        });

        activeGameId = gamesCount;
        gamesPlayed[gamesCount] = game;
        gamesCount += 1;
        gameActive = true;
        lastPlayed = now;
    }

    function reveal(uint256 _secretNumber, bytes32 _salt, bytes32 _nextSecretHash) public {
        require(msg.sender == ownerAddr);
        require(gameActive);
        require(_secretNumber >= 1 && _secretNumber <= 10);
        require(_nextSecretHash != bytes32(0));
        require(keccak256(_secretNumber, _salt) == secretHash);

        Game storage game = gamesPlayed[activeGameId];
        game.resolved = true;
        gameActive = false;
        secretHash = _nextSecretHash;

        if (game.number == _secretNumber) {
            uint256 prize = this.balance - totalPendingWithdrawals;
            pendingWithdrawals[game.player] += prize;
            totalPendingWithdrawals += prize;
        }
    }

    function claimTimeout() public {
        require(gameActive);
        Game storage game = gamesPlayed[activeGameId];
        require(msg.sender == game.player);
        require(now > game.timestamp + 1 days);

        game.resolved = true;
        gameActive = false;

        uint256 prize = this.balance - totalPendingWithdrawals;
        pendingWithdrawals[game.player] += prize;
        totalPendingWithdrawals += prize;
    }

    function withdraw() public {
        uint256 amount = pendingWithdrawals[msg.sender];
        require(amount > 0);

        pendingWithdrawals[msg.sender] = 0;
        totalPendingWithdrawals -= amount;
        msg.sender.transfer(amount);
    }

    function kill() public {
        require(msg.sender == ownerAddr);
        require(!gameActive);
        require(totalPendingWithdrawals < 1);
        require(now > lastPlayed + 1 days);
        selfdestruct(ownerAddr);
    }

    function() public payable { }
}