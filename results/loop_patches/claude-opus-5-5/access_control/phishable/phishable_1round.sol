pragma solidity ^0.4.22;

contract Phishable {
    address public owner;

    constructor (address _owner) public {
        owner = _owner;
    }

    function () public payable {} // collect ether

    function withdrawAll(address _recipient) public {
        // Fixed: authenticate the direct caller instead of tx.origin,
        // so an intermediary (phishing) contract can no longer act on the owner's behalf.
        require(msg.sender == owner);
        _recipient.transfer(address(this).balance);
    }
}