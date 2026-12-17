pragma solidity ^0.4.24;

contract ModifierEntrancy {
    mapping (address => uint) public tokenBalance;
    string constant name = "Nu Token";

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    modifier hasNoBalance() {
        require(tokenBalance[msg.sender] == 0);
        _;
    }

    function airDrop() public nonReentrant hasNoBalance {
        // Effects: update state BEFORE any external interaction
        tokenBalance[msg.sender] += 20;

        // Interaction: external call happens last.
        // If it fails, the whole transaction (including the balance update) reverts.
        require(
            keccak256(abi.encodePacked("Nu Token")) == Bank(msg.sender).supportsToken()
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
            // This re-entrant call now fails: the lock is held, and the balance is already non-zero
            ModifierEntrancy(msg.sender).airDrop();
        }
        return keccak256(abi.encodePacked("Nu Token"));
    }

    function call(address token) public {
        ModifierEntrancy(token).airDrop();
    }
}