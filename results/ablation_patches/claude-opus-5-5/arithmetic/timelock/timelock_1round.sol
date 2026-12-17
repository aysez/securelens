pragma solidity ^0.4.10;

contract TimeLock {

    mapping(address => uint) public balances;
    mapping(address => uint) public lockTime;

    function deposit() public payable {
        uint newBalance = balances[msg.sender] + msg.value;
        require(newBalance >= balances[msg.sender]);      // overflow check
        balances[msg.sender] = newBalance;

        uint newLock = now + 1 weeks;
        require(newLock >= now);                          // overflow check
        lockTime[msg.sender] = newLock;
    }

    function increaseLockTime(uint _secondsToIncrease) public {
        uint newLock = lockTime[msg.sender] + _secondsToIncrease;
        require(newLock >= lockTime[msg.sender]);         // prevents wrap-around to an early unlock time
        lockTime[msg.sender] = newLock;
    }

    function withdraw() public {
        require(balances[msg.sender] > 0);
        require(now > lockTime[msg.sender]);

        uint transferValue = balances[msg.sender];
        balances[msg.sender] = 0;                         // effects before interaction
        msg.sender.transfer(transferValue);
    }
}