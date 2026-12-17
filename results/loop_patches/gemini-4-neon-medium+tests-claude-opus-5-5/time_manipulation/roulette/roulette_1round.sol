pragma solidity ^0.4.25;

contract Roulette {
    uint public pastBlockTime; // Kept for public interface compatibility
    uint private pastBlockNumber; // Forces one bet per block using block.number

    struct Bet {
        uint256 blockNumber;
        bool active;
    }

    mapping(address => Bet) private bets;

    constructor() public payable {} // initially fund contract

    // fallback function used to make a bet
    function () public payable {
        require(msg.value == 10 ether); // must send 10 ether to play
        require(block.number != pastBlockNumber); // only 1 transaction per block
        require(!bets[msg.sender].active || block.number > bets[msg.sender].blockNumber + 256);

        pastBlockNumber = block.number;
        bets[msg.sender] = Bet({
            blockNumber: block.number,
            active: true
        });
    }

    // resolve a previously placed bet in a subsequent block using its blockhash
    function claim() public {
        Bet storage bet = bets[msg.sender];
        require(bet.active);
        require(block.number > bet.blockNumber);

        uint256 betBlock = bet.blockNumber;
        bet.active = false;
        bet.blockNumber = 0;

        bytes32 bhash = blockhash(betBlock);
        if (bhash != bytes32(0)) {
            uint256 random = uint256(keccak256(abi.encodePacked(bhash, msg.sender, betBlock)));
            if (random % 15 == 0) {
                msg.sender.transfer(address(this).balance);
            }
        }
    }
}