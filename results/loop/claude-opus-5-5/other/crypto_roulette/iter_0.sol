pragma solidity ^0.4.24;

contract CryptoRoulette {

    uint256 public constant MAX_NUMBER = 20;
    uint256 public constant BET_PRICE  = 0.1 ether;

    address public ownerAddr;
    uint256 public lastPlayed;
    uint256 public pendingBets;

    struct Bet {
        uint256 number;
        uint256 targetBlock; // 0 == no active bet
    }

    // One active bet per player; no unbounded array
    mapping(address => Bet) public bets;

    event BetPlaced(address indexed player, uint256 number, uint256 targetBlock);
    event BetSettled(
        address indexed player,
        uint256 number,
        uint256 winningNumber,
        bool won,
        uint256 payout
    );
    event BetExpired(address indexed player, uint256 number);

    modifier onlyOwner() {
        require(msg.sender == ownerAddr);
        _;
    }

    constructor() public {
        ownerAddr = msg.sender;
    }

    /// Step 1: commit to a number. The outcome depends on a FUTURE block hash.
    function play(uint256 number) external payable {
        require(msg.value == BET_PRICE);
        require(number >= 1 && number <= MAX_NUMBER);
        require(bets[msg.sender].targetBlock == 0); // one bet at a time

        uint256 target = block.number + 1;
        bets[msg.sender] = Bet({ number: number, targetBlock: target });   // explicit, in mapping
        pendingBets += 1;
        lastPlayed = now;

        emit BetPlaced(msg.sender, number, target);
    }

    /// Step 2: settle once the target block has been mined (within 256 blocks).
    function settle() external {
        Bet memory bet = bets[msg.sender];
        require(bet.targetBlock != 0);
        require(block.number > bet.targetBlock);

        // Effects before interactions
        delete bets[msg.sender];
        pendingBets -= 1;

        bytes32 hash = blockhash(bet.targetBlock);
        if (hash == bytes32(0)) {
            // More than 256 blocks passed: hash unavailable, bet is forfeited.
            // (Prevents waiting for a favourable outcome.)
            emit BetExpired(msg.sender, bet.number);
            return;
        }

        uint256 winningNumber =
            (uint256(keccak256(abi.encodePacked(hash, msg.sender))) % MAX_NUMBER) + 1;

        bool won = (bet.number == winningNumber);
        uint256 payout = 0;

        if (won) {
            payout = address(this).balance;
            msg.sender.transfer(payout);
        }

        emit BetSettled(msg.sender, bet.number, winningNumber, won, payout);
    }

    function kill() external onlyOwner {
        require(now > lastPlayed + 1 days);
        require(pendingBets == 0); // never destroy unresolved bets
        selfdestruct(ownerAddr);
    }

    function() external payable { }
}