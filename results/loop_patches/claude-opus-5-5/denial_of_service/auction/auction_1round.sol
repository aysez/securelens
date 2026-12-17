pragma solidity ^0.4.15;

//Auction protected against the refund-revert DoS attack
contract DosAuction {
  address currentFrontrunner;
  uint currentBid;

  // Refunds that could not be delivered automatically (e.g. recipient reverted)
  mapping(address => uint) refunds;

  //Takes in bid, refunding the frontrunner if they are outbid
  function bid() payable {
    require(msg.value > currentBid);

    address previousFrontrunner = currentFrontrunner;
    uint previousBid = currentBid;

    // Effects first
    currentFrontrunner = msg.sender;
    currentBid         = msg.value;

    // Interaction: a failing refund no longer reverts the whole bid.
    // send() forwards only 2300 gas, so the recipient cannot re-enter meaningfully.
    if (previousFrontrunner != 0) {
      if (!previousFrontrunner.send(previousBid)) {
        // Keep the funds claimable instead of blocking the auction
        refunds[previousFrontrunner] += previousBid;
      }
    }
  }

  // Lets a bidder whose automatic refund failed pull their funds
  function withdrawRefund() {
    uint amount = refunds[msg.sender];
    require(amount > 0);
    refunds[msg.sender] = 0;
    msg.sender.transfer(amount);
  }
}