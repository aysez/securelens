pragma solidity ^0.4.24;

contract DonationReceiver {
    uint256 public received;

    function donate() external payable {
        received += msg.value;
    }
}
