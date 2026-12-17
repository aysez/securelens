pragma solidity ^0.4.10;

library SafeMath {
    function add(uint a, uint b) internal constant returns (uint) {
        uint c = a + b;
        require(c >= a);
        return c;
    }
}

contract TimeLock {
    using SafeMath for uint;

    mapping(address => uint) public balances;
    mapping(address => uint) public lockTime;

    function deposit() public payable {
        balances[msg.sender] = balances[msg.sender].add(msg.value);
        uint newLockTime = now.add(1 weeks);
        if (newLockTime > lockTime[msg.sender]) {
            lockTime[msg.sender] = newLockTime;
        }
    }

    function increaseLockTime(uint _secondsToIncrease) public {
        lockTime[msg.sender] = lockTime[msg.sender].add(_secondsToIncrease);
    }

    function withdraw() public {
        require(balances[msg.sender] > 0);
        require(now > lockTime[msg.sender]);
        uint transferValue = balances[msg.sender];
        balances[msg.sender] = 0;
        msg.sender.transfer(transferValue);
    }
}