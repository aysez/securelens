pragma solidity ^0.4.24;

contract ModifierEntrancy {
    mapping (address => uint) public tokenBalance;
    string constant name = "Nu Token";

    function airDrop() hasNoBalance supportsToken public {
        tokenBalance[msg.sender] += 20;
    }

    // Checks-Effects-Interactions:
    // The function body (the effect: crediting the balance) runs first,
    // and the external call to msg.sender happens only afterwards.
    // Any re-entrant call to airDrop() then fails hasNoBalance, because
    // the caller's balance is already non-zero. That revert makes the
    // whole transaction revert, so at most one airdrop per address is possible.
    // If the caller does not support the token, the require fails and the
    // balance update is rolled back as well.
    modifier supportsToken() {
        _;
        require(keccak256(abi.encodePacked("Nu Token")) == Bank(msg.sender).supportsToken());
    }

    modifier hasNoBalance {
        require(tokenBalance[msg.sender] == 0);
        _;
    }
}

contract Bank {
    function supportsToken() external pure returns(bytes32) {
        return(keccak256(abi.encodePacked("Nu Token")));
    }
}

contract attack {
    bool hasBeenCalled;
    function supportsToken() external returns(bytes32) {
        if(!hasBeenCalled) {
            hasBeenCalled = true;
            ModifierEntrancy(msg.sender).airDrop();
        }
        return(keccak256(abi.encodePacked("Nu Token")));
    }
    function call(address token) public {
        ModifierEntrancy(token).airDrop();
    }
}