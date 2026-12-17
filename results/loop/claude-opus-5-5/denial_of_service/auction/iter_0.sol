pragma solidity ^0.4.15;

contract DosAuction {
    address public currentFrontrunner;
    uint public currentBid;

    // Funds that outbid bidders can withdraw
    mapping(address => uint) public refunds;

    function bid() public payable {
        require(msg.value > currentBid);

        // Record the refund instead of pushing it (no external call here)
        if (currentFrontrunner != address(0)) {
            refunds[currentFrontrunner] += currentBid;
        }

        currentFrontrunner = msg.sender;
        currentBid         = msg.value;
    }

    // Each bidder pulls their own refund
    function withdrawRefund() public {
        uint refund = refunds[msg.sender];
        require(refund > 0);

        // Checks-Effects-Interactions: zero the balance before transferring
        refunds[msg.sender] = 0;

        // If this fails, only the caller is affected; their balance is restored by revert
        msg.sender.transfer(refund);
    }
}