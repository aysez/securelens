pragma solidity ^0.4.10;

contract TimeLock {
    mapping(address => uint) public balances;
    mapping(address => uint) public lockTime;

    function deposit() public payable {
        balances[msg.sender] += msg.value;

        uint newLockTime = now + 1 weeks;

        if (newLockTime > lockTime[msg.sender]) {
            lockTime[msg.sender] = newLockTime;
        }
    }

    function increaseLockTime(uint _secondsToIncrease) public {
        uint currentLockTime = lockTime[msg.sender];

        // Prevent unsigned integer overflow.
        require(_secondsToIncrease <= uint(-1) - currentLockTime);

        lockTime[msg.sender] = currentLockTime + _secondsToIncrease;
    }

    function withdraw() public {
        require(balances[msg.sender] > 0);
        require(now > lockTime[msg.sender]);

        uint transferValue = balances[msg.sender];
        balances[msg.sender] = 0;

        msg.sender.transfer(transferValue);
    }
}