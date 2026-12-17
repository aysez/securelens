pragma solidity ^0.4.19;

contract ReentrancyDAO {
    mapping (address => uint) credit;
    uint balance;

    function withdrawAll() public {
        uint oCredit = credit[msg.sender];
        if (oCredit > 0) {
            // Effects: update state BEFORE the external call
            credit[msg.sender] = 0;
            balance -= oCredit;

            // Interaction: external call last.
            // A re-entrant call now sees credit == 0 and cannot withdraw again.
            bool callResult = msg.sender.call.value(oCredit)();
            // On failure the whole tx reverts, restoring credit and balance.
            require(callResult);
        }
    }

    function deposit() public payable {
        credit[msg.sender] += msg.value;
        balance += msg.value;
    }
}