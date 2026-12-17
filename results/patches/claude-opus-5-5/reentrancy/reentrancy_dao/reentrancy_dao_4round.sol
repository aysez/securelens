pragma solidity ^0.4.19;

contract ReentrancyDAO {
    mapping (address => uint) credit;
    uint balance;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function withdrawAll() public nonReentrant {
        uint oCredit = credit[msg.sender];
        if (oCredit > 0) {
            // Effects: update state BEFORE the external call
            credit[msg.sender] = 0;
            balance -= oCredit;

            // Interaction: external call happens last
            bool callResult = msg.sender.call.value(oCredit)();
            require(callResult);
        }
    }

    function deposit() public payable nonReentrant {
        credit[msg.sender] += msg.value;
        balance += msg.value;
    }
}