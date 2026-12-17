pragma solidity ^0.8.0;

contract TimeLock {
    mapping(address => uint256) public balances;
    mapping(address => uint256) public lockTime;

    function deposit() public payable {
        balances[msg.sender] += msg.value;

        uint256 newLockTime = block.timestamp + 1 weeks;

        // Prevent deposits from shortening an existing lock.
        if (newLockTime > lockTime[msg.sender]) {
            lockTime[msg.sender] = newLockTime;
        }
    }

    function increaseLockTime(uint256 _secondsToIncrease) public {
        // Solidity 0.8+ automatically reverts on overflow.
        lockTime[msg.sender] += _secondsToIncrease;
    }

    function withdraw() public {
        require(balances[msg.sender] > 0, "Insufficient balance");
        require(block.timestamp > lockTime[msg.sender], "Funds are locked");

        uint256 transferValue = balances[msg.sender];
        balances[msg.sender] = 0;

        (bool success, ) = payable(msg.sender).call{value: transferValue}("");
        require(success, "Transfer failed");
    }
}