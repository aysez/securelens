pragma solidity ^0.4.22;

contract Phishable {
    address public owner;

    modifier onlyOwner() {
        // Use msg.sender instead of tx.origin so intermediary (phishing)
        // contracts cannot act on the owner's behalf.
        require(msg.sender == owner, "Caller is not the owner");
        _;
    }

    constructor(address _owner) public {
        owner = _owner;
    }

    function () public payable {} // collect ether

    function withdrawAll(address _recipient) public onlyOwner {
        _recipient.transfer(address(this).balance);
    }
}