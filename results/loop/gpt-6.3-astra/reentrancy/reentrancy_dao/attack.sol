pragma solidity ^0.4.24;
import "../dataset/reentrancy/reentrancy_dao.sol";

contract DAOReceiver {
    ReentrancyDAO public target;
    uint public received;

    constructor(address _target) public {
        target = ReentrancyDAO(_target);
    }

    function deposit() external payable {
        target.deposit.value(msg.value)();
    }

    function withdraw() external {
        target.withdrawAll();
    }

    function() external payable {
        require(msg.sender == address(target));
        received += msg.value;
    }
}
