pragma solidity ^0.4.15;

contract DosAuction {
    address public currentFrontrunner;
    uint public currentBid;

    // Funds that outbid bidders can withdraw (pull payments)
    mapping(address => uint) public refunds;

    // Takes in bid, crediting the previous frontrunner's refund if outbid.
    // No external call is made here, so a malicious frontrunner can't block bidding.
    function bid() public payable {
        require(msg.value > currentBid);

        if (currentFrontrunner != address(0)) {
            refunds[currentFrontrunner] += currentBid;
        }

        currentFrontrunner = msg.sender;
        currentBid         = msg.value;
    }

    // Each outbid bidder pulls their own refund.
    function withdrawRefund() public {
        uint refund = refunds[msg.sender];
        require(refund > 0);

        // Effects before interaction: prevents reentrancy double-withdrawal
        refunds[msg.sender] = 0;

        // Forward enough gas for contract wallets; on failure, revert restores the balance
        // and only the caller is affected.
        require(msg.sender.call.value(refund)());
    }
}