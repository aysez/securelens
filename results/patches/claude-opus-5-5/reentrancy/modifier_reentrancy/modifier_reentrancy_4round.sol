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

    // Order: reentrancy guard -> checks -> effects -> external interaction
    function airDrop() public nonReentrant hasNoBalance {
        // Effect first: update state before any external call
        tokenBalance[msg.sender] += 20;

        // Interaction last: external call happens after state is updated
        require(_supportsToken(msg.sender));
    }

    function _supportsToken(address account) internal returns (bool) {
        return keccak256(abi.encodePacked("Nu Token")) == Bank(account).supportsToken();
    }

    modifier hasNoBalance {
        require(tokenBalance[msg.sender] == 0);
        _;
    }
}

contract Bank {
    function supportsToken() external pure returns (bytes32) {
        return (keccak256(abi.encodePacked("Nu Token")));
    }
}

contract attack {
    bool hasBeenCalled;

    function supportsToken() external returns (bytes32) {
        if (!hasBeenCalled) {
            hasBeenCalled = true;
            ModifierEntrancy(msg.sender).airDrop();
        }
        return (keccak256(abi.encodePacked("Nu Token")));
    }

    function call(address token) public {
        ModifierEntrancy(token).airDrop();
    }
}