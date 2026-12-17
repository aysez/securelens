pragma solidity ^0.4.19;

contract ReentrancyDAO {
    mapping(address => uint) credit;
    uint balance;

    function withdrawAll() public {
        uint oCredit = credit[msg.sender];

        if (oCredit > 0) {
            // Effects: update state before the external call.
            credit[msg.sender] = 0;
            balance -= oCredit;

            // Interaction: transfer Ether after updating state.
            bool callResult = msg.sender.call.value(oCredit)();
            require(callResult);
        }
    }

    function deposit() public payable {
        credit[msg.sender] += msg.value;
        balance += msg.value;
    }
}