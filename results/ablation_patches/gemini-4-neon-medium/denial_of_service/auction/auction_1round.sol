pragma solidity ^0.4.15;

//Auction fixed against DoS attack
contract DosAuction {
    address currentFrontrunner;
    uint currentBid;
    mapping(address => uint) refunds;

    //Takes in bid, refunding the frontrunner if they are outbid
    function bid() public payable {
        require(msg.value > currentBid);

        address previousFrontrunner = currentFrontrunner;
        uint previousBid = currentBid;

        currentFrontrunner = msg.sender;
        currentBid         = msg.value;

        if (previousFrontrunner != 0) {
            if (!previousFrontrunner.send(previousBid)) {
                refunds[previousFrontrunner] += previousBid;
            }
        }
    }

    //Fallback withdrawal for frontrunners whose automatic refund failed
    function withdraw() public {
        uint refund = refunds[msg.sender];
        require(refund > 0);

        refunds[msg.sender] = 0;
        require(msg.sender.call.value(refund)());
    }
}