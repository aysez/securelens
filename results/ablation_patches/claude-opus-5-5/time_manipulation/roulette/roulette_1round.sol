pragma solidity ^0.4.25;

contract Roulette {
    uint public pastBlockTime; // Forces one bet per block (now stores block.number, not timestamp)

    // Block in which each player's not-yet-settled bet was placed (0 = none).
    mapping(address => uint) private pendingBetBlock;

    constructor() public payable {} // initially fund contract

    // fallback function used to make a bet
    //  - send exactly 10 ether to place a bet (settles your previous bet first)
    //  - send 0 ether to settle your pending bet without placing a new one
    function () public payable {
        if (msg.value == 0) {
            uint betBlock = pendingBetBlock[msg.sender];
            require(betBlock != 0 && block.number > betBlock); // something to settle, hash available
            bool wonOnly = _resolve(msg.sender);
            if (wonOnly) {
                msg.sender.transfer(address(this).balance);
            }
            return;
        }

        require(msg.value == 10 ether);          // must send 10 ether to play
        require(block.number != pastBlockTime);  // only 1 bet per block (miner cannot shift block.number)
        pastBlockTime = block.number;

        bool won = false;
        if (pendingBetBlock[msg.sender] != 0) {
            // Previous bet is necessarily in an earlier block, so its hash is available.
            won = _resolve(msg.sender);
        }

        // Record the new bet; its outcome is fixed by this block's hash,
        // which is unknown while this transaction executes.
        pendingBetBlock[msg.sender] = block.number;

        if (won) {
            msg.sender.transfer(address(this).balance); // interaction last
        }
    }

    // Clears the player's pending bet and returns whether it won.
    function _resolve(address player) private returns (bool) {
        uint betBlock = pendingBetBlock[player];
        pendingBetBlock[player] = 0;

        bytes32 h = blockhash(betBlock);
        if (h == bytes32(0)) {
            return false; // older than 256 blocks: expired, counts as a loss
        }
        return uint(keccak256(abi.encodePacked(h, player, betBlock))) % 15 == 0; // 1 in 15, as before
    }
}