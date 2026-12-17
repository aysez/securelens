pragma solidity ^0.4.18;

contract MockToken {
    mapping(address => uint256) public balanceOf;

    function mint(address recipient, uint256 amount) public {
        balanceOf[recipient] += amount;
    }

    function transfer(address recipient, uint256 amount)
        public
        returns (bool)
    {
        require(balanceOf[msg.sender] >= amount);
        balanceOf[msg.sender] -= amount;
        balanceOf[recipient] += amount;
        return true;
    }
}
