pragma solidity ^0.4.15;

// Auction protected against DoS attack via fallback pull-payment
contract DosAuction {
  address currentFrontrunner;
  uint currentBid;
  mapping(address => uint) refunds;

  // Takes in bid, refunding the frontrunner if they are outbid
  function bid() public payable {
    require(msg.value > currentBid);

    address previousFrontrunner = currentFrontrunner;
    uint previousBid = currentBid;

    currentFrontrunner = msg.sender;
    currentBid = msg.value;

    if (previousFrontrunner != 0) {
      // Attempt direct refund; if it fails, record it for later withdrawal
      // instead of reverting the new bid.
      if (!previousFrontrunner.send(previousBid)) {
        refunds[previousFrontrunner] += previousBid;
      }
    }
  }

  // Allows a previous frontrunner whose direct refund failed to withdraw
  function withdraw() public {
    uint amount = refunds[msg.sender];
    require(amount > 0);

    refunds[msg.sender] = 0;
    msg.sender.transfer(amount);
  }
}