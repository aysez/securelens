pragma solidity ^0.4.25;

contract Roulette {
    uint public pastBlockTime; // kept for interface compatibility (informational only)

    struct Bet {
        uint stake;
        uint betBlock;
    }

    mapping(address => Bet) public bets;
    uint public totalPendingStakes;
    uint public lastBetBlock; // forces one bet per block (block-number based)

    event BetPlaced(address indexed player, uint betBlock);
    event BetSettled(address indexed player, bool won, uint payout);

    constructor() public payable {} // initially fund contract

    // fallback function used to make a bet
    function () public payable {
        require(msg.value == 10 ether);           // must send 10 ether to play
        require(block.number != lastBetBlock);    // only 1 bet per block
        require(bets[msg.sender].stake == 0);     // one pending bet per player

        lastBetBlock = block.number;
        pastBlockTime = now;                      // informational only, NOT used for randomness

        bets[msg.sender] = Bet({stake: msg.value, betBlock: block.number});
        totalPendingStakes += msg.value;

        emit BetPlaced(msg.sender, block.number);
        // No payout here: the outcome is unknown at bet time.
    }

    // Settle a bet using the hash of a block mined AFTER the bet was placed.
    function settleBet() external {
        Bet storage b = bets[msg.sender];
        uint stake = b.stake;
        require(stake > 0);
        require(block.number > b.betBlock + 1);

        uint targetBlock = b.betBlock + 1;
        bytes32 h = blockhash(targetBlock);

        // clear bet before any transfer
        b.stake = 0;
        totalPendingStakes -= stake;

        if (h == bytes32(0)) {
            // Too old to settle (beyond 256 blocks): refund the stake.
            msg.sender.transfer(stake);
            emit BetSettled(msg.sender, false, stake);
            return;
        }

        uint random = uint(keccak256(abi.encodePacked(h, msg.sender, targetBlock)));
        if (random % 15 == 0) {
            // winner takes the pot, excluding other players' pending stakes
            uint payout = address(this).balance - totalPendingStakes;
            msg.sender.transfer(payout);
            emit BetSettled(msg.sender, true, payout);
        } else {
            emit BetSettled(msg.sender, false, 0);
        }
    }
}