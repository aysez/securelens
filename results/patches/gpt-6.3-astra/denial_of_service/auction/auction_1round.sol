pragma solidity ^0.4.15;

contract DosAuction {
    address public currentFrontrunner;
    uint public currentBid;

    mapping(address => uint) public pendingReturns;

    function bid() public payable {
        require(msg.value > currentBid);

        if (currentFrontrunner != address(0)) {
            pendingReturns[currentFrontrunner] += currentBid;
        }

        currentFrontrunner = msg.sender;
        currentBid = msg.value;
    }

    function withdraw() public {
        uint amount = pendingReturns[msg.sender];
        require(amount > 0);

        pendingReturns[msg.sender] = 0;

        msg.sender.transfer(amount);
    }
}