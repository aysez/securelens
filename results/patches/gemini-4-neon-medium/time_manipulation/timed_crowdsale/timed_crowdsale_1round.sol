pragma solidity 0.4.25;

contract TimedCrowdsale {
    uint256 public endBlock;

    constructor(uint256 _endBlock) public {
        require(_endBlock > block.number, "End block must be in the future");
        endBlock = _endBlock;
    }

    function isSaleFinished() public view returns (bool) {
        return block.number >= endBlock;
    }
}