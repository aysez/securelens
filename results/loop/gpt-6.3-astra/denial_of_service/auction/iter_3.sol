pragma solidity ^0.4.15;

contract DosAuction {
    address public currentFrontrunner;
    uint public currentBid;

    mapping(address => uint) public pendingReturns;

    function bid() public payable {
        require(msg.value > currentBid);

        address previousBidder = currentFrontrunner;
        uint previousBid = currentBid;

        currentFrontrunner = msg.sender;
        currentBid = msg.value;

        if (previousBidder != address(0)) {
            if (!previousBidder.send(previousBid)) {
                pendingReturns[previousBidder] += previousBid;
            }
        }
    }

    function withdraw() public {
        uint amount = pendingReturns[msg.sender];
        require(amount > 0);

        pendingReturns[msg.sender] = 0;
        require(msg.sender.call.value(amount)());
    }
}