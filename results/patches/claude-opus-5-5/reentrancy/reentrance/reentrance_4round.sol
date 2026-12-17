pragma solidity ^0.4.18;

contract Reentrance {

    mapping(address => uint) public balances;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function donate(address _to) public payable {
        // Overflow check (no SafeMath built-in in 0.4.x)
        require(balances[_to] + msg.value >= balances[_to]);
        balances[_to] += msg.value;
    }

    function balanceOf(address _who) public view returns (uint balance) {
        return balances[_who];
    }

    function withdraw(uint _amount) public nonReentrant {
        // Checks
        require(balances[msg.sender] >= _amount);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _amount;

        // Interactions: external call last; revert everything if it fails
        require(msg.sender.call.value(_amount)());
    }

    function() public payable {}
}