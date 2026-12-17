pragma solidity ^0.4.24;

contract ModifierEntrancy {
    mapping (address => uint) public tokenBalance;
    string constant name = "Nu Token";

    bool private locked;

    // Reentrancy guard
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

    // Checks -> Effects -> Interactions
    function airDrop() public nonReentrant hasNoBalance {
        // Effect: update state BEFORE any external call
        tokenBalance[msg.sender] += 20;

        // Interaction: external call happens last.
        // If it fails, the whole transaction (including the balance update) reverts.
        require(_supportsToken(msg.sender));
    }

    function _supportsToken(address account) internal view returns (bool) {
        return keccak256(abi.encodePacked(name)) == Bank(account).supportsToken();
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