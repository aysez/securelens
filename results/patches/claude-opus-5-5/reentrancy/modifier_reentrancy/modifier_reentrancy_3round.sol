pragma solidity ^0.4.24;

contract ModifierEntrancy {
    mapping (address => uint) public tokenBalance;
    string constant name = "Nu Token";

    bool private locked;

    modifier nonReentrant() {
        require(!locked, "Reentrant call");
        locked = true;
        _;
        locked = false;
    }

    modifier hasNoBalance() {
        require(tokenBalance[msg.sender] == 0);
        _;
    }

    // Checks -> Effects -> Interactions
    function airDrop() public nonReentrant hasNoBalance {
        // Effects: update state BEFORE any external call
        tokenBalance[msg.sender] += 20;

        // Interactions: external call performed last.
        // If it fails, the whole tx (including the state change) reverts.
        require(
            keccak256(abi.encodePacked(name)) == Bank(msg.sender).supportsToken(),
            "Caller does not support token"
        );
    }
}

contract Bank {
    function supportsToken() external pure returns (bytes32) {
        return keccak256(abi.encodePacked("Nu Token"));
    }
}

contract attack {
    bool hasBeenCalled;

    function supportsToken() external returns (bytes32) {
        if (!hasBeenCalled) {
            hasBeenCalled = true;
            ModifierEntrancy(msg.sender).airDrop(); // now reverts
        }
        return keccak256(abi.encodePacked("Nu Token"));
    }

    function call(address token) public {
        ModifierEntrancy(token).airDrop();
    }
}