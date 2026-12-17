pragma solidity ^0.4.15;

contract DosAuction {
    address currentFrontrunner;
    uint currentBid;
    mapping(address => uint) refunds;

    function bid() public payable {
        require(msg.value > currentBid);

        if (currentFrontrunner != 0) {
            refunds[currentFrontrunner] += currentBid;
        }

        currentFrontrunner = msg.sender;
        currentBid = msg.value;
    }

    function withdraw() public {
        uint refund = refunds[msg.sender];
        require(refund > 0);

        refunds[msg.sender] = 0;
        msg.sender.transfer(refund);
    }
}