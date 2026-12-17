pragma solidity ^0.4.25;

contract Wallet {
    uint[] private bonusCodes;
    address private owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() public {
        bonusCodes = new uint[](0);
        owner = msg.sender;
    }

    function () public payable {
    }

    function PushBonusCode(uint c) public onlyOwner {
        bonusCodes.push(c);
    }

    function PopBonusCode() public onlyOwner {
        // Fix: prevent length underflow on an empty array
        require(bonusCodes.length > 0);
        delete bonusCodes[bonusCodes.length - 1];
        bonusCodes.length--;
    }

    function UpdateBonusCodeAt(uint idx, uint c) public onlyOwner {
        require(idx < bonusCodes.length);
        bonusCodes[idx] = c;
    }

    function Destroy() public onlyOwner {
        selfdestruct(msg.sender);
    }
}