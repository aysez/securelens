pragma solidity ^0.4.15;

contract AuctionBidder {
    function placeBid(address auction) public payable {
        require(auction.call.value(msg.value)(
            bytes4(keccak256("bid()"))
        ));
    }

    function() public payable {}
}
