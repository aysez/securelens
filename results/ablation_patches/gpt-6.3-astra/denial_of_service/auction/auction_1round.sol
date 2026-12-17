pragma solidity ^0.4.15;

contract DosAuction {
    address public currentFrontrunner;
    uint public currentBid;

    mapping(address => uint) public pendingReturns;

    function bid() public payable {
        require(msg.value > currentBid);

        address previousFrontrunner = currentFrontrunner;
        uint previousBid = currentBid;

        currentFrontrunner = msg.sender;
        currentBid = msg.value;

        if (previousFrontrunner != address(0)) {
            if (!previousFrontrunner.send(previousBid)) {
                pendingReturns[previousFrontrunner] += previousBid;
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