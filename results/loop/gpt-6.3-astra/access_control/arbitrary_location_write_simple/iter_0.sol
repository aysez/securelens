pragma solidity ^0.4.25;

contract Wallet {
    uint[] private bonusCodes;
    address private owner;

    modifier onlyOwner() {
        require(msg.sender == owner, "Unauthorized");
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    function () public payable {
    }

    function PushBonusCode(uint c) public onlyOwner {
        require(bonusCodes.length < uint(-1), "Array overflow");
        bonusCodes.push(c);
    }

    function PopBonusCode() public onlyOwner {
        require(bonusCodes.length > 0, "Array is empty");
        bonusCodes.length--;
    }

    function UpdateBonusCodeAt(uint idx, uint c) public onlyOwner {
        require(idx < bonusCodes.length, "Index out of bounds");
        bonusCodes[idx] = c;
    }

    function Destroy() public onlyOwner {
        selfdestruct(msg.sender);
    }
}