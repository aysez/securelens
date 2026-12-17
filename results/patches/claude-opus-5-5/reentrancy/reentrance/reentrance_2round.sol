pragma solidity ^0.4.18;

contract Reentrance {

    mapping(address => uint) public balances;

    // Simple reentrancy guard
    bool private locked;

    modifier noReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function donate(address _to) public payable {
        // Overflow protection
        require(balances[_to] + msg.value >= balances[_to]);
        balances[_to] += msg.value;
    }

    function balanceOf(address _who) public view returns (uint balance) {
        return balances[_who];
    }

    function withdraw(uint _amount) public noReentrant {
        // Checks
        require(balances[msg.sender] >= _amount);

        // Effects: update state BEFORE the external call
        balances[msg.sender] -= _amount;

        // Interactions: external call last, and revert on failure
        require(msg.sender.call.value(_amount)());
    }

    function() public payable {}
}