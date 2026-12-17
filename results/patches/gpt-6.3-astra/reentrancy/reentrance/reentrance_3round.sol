pragma solidity ^0.4.18;

contract Reentrance {

    mapping(address => uint) public balances;

    function donate(address _to) public payable {
        balances[_to] += msg.value;
    }

    function balanceOf(address _who) public view returns (uint balance) {
        return balances[_who];
    }

    function withdraw(uint _amount) public {
        require(balances[msg.sender] >= _amount);

        // Update state before making the external call.
        balances[msg.sender] -= _amount;

        // Revert the transaction if the transfer fails.
        require(msg.sender.call.value(_amount)());
    }

    function() public payable {}
}