pragma solidity ^0.4.15;

contract Reentrance {
    mapping (address => uint) userBalance;

    function getBalance(address u) constant returns(uint){
        return userBalance[u];
    }

    function addToBalance() payable{
        userBalance[msg.sender] += msg.value;
    }

    function withdrawBalance(){
        // Checks: read the amount owed
        uint amount = userBalance[msg.sender];

        // Effects: clear the balance BEFORE the external call,
        // so any re-entrant call sees a zero balance
        userBalance[msg.sender] = 0;

        // Interaction: external call last.
        // On failure, throw reverts all state changes (including the zeroing),
        // so the user's balance is preserved exactly as in the original.
        if( ! (msg.sender.call.value(amount)() ) ){
            throw;
        }
    }
}