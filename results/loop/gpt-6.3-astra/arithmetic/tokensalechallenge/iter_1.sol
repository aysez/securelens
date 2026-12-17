pragma solidity ^0.4.21;

contract TokenSaleChallenge {
    mapping(address => uint256) public balanceOf;
    uint256 constant PRICE_PER_TOKEN = 1 ether;

    function TokenSaleChallenge(address _player) public payable {
        require(msg.value == 1 ether);
    }

    function isComplete() public view returns (bool) {
        return address(this).balance < 1 ether;
    }

    function buy(uint256 numTokens) public payable {
        // Validate exact payment without multiplication overflow.
        require(msg.value % PRICE_PER_TOKEN == 0);
        require(msg.value / PRICE_PER_TOKEN == numTokens);

        // Prevent balance addition overflow.
        require(balanceOf[msg.sender] <= uint256(-1) - numTokens);

        balanceOf[msg.sender] += numTokens;
    }

    function sell(uint256 numTokens) public {
        // Prevent balance subtraction underflow.
        require(balanceOf[msg.sender] >= numTokens);

        // Prevent payout multiplication overflow.
        require(numTokens <= uint256(-1) / PRICE_PER_TOKEN);

        balanceOf[msg.sender] -= numTokens;
        msg.sender.transfer(numTokens * PRICE_PER_TOKEN);
    }
}