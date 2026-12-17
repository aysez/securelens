pragma solidity ^0.4.18;

contract Token {

    mapping(address => uint) balances;
    uint public totalSupply;

    function Token(uint _initialSupply) public {
        balances[msg.sender] = totalSupply = _initialSupply;
    }

    function transfer(address _to, uint _value) public returns (bool) {
        // Fix: the original check `balances[msg.sender] - _value >= 0` was always true
        // for uint, so the subtraction could underflow. Compare before subtracting.
        require(balances[msg.sender] >= _value);
        // Defensive overflow guard on the recipient. Honest users can never hit it,
        // because all balances together never exceed totalSupply.
        require(balances[_to] + _value >= balances[_to]);

        balances[msg.sender] -= _value;
        balances[_to] += _value;
        return true;
    }

    function balanceOf(address _owner) public constant returns (uint balance) {
        return balances[_owner];
    }
}