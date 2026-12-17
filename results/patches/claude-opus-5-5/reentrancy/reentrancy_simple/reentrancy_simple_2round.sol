pragma solidity ^0.4.15;

contract Reentrance {
    mapping (address => uint) userBalance;

    function getBalance(address u) constant returns (uint) {
        return userBalance[u];
    }

    function addToBalance() payable {
        userBalance[msg.sender] += msg.value;
    }

    function withdrawBalance() {
        // Checks
        uint amount = userBalance[msg.sender];
        require(amount > 0);

        // Effects: update state BEFORE the external call
        userBalance[msg.sender] = 0;

        // Interaction: external call happens last
        if (!(msg.sender.call.value(amount)())) {
            throw; // reverts the whole tx, including the zeroing above
        }
    }
}