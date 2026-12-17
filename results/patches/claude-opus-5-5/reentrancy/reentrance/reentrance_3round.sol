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
        // Overflow check (Solidity 0.4.x has no built-in checked math)
        require(balances[_to] + msg.value >= balances[_to]);
        balances[_to] += msg.value;
    }

    function balanceOf(address _who) public view returns (uint balance) {
        return balances[_who];
    }

    function withdraw(uint _amount) public nonReentrant {
        // Checks
        require(balances[msg.sender] >= _amount);

        // Effects (update state BEFORE the external call)
        balances[msg.sender] -= _amount;

        // Interactions
        msg.sender.transfer(_amount);
    }

    function() public payable {}
}