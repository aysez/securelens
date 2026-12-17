pragma solidity ^0.4.24;

contract ModifierEntrancy {
    mapping(address => uint) public tokenBalance;
    string constant name = "Nu Token";

    function airDrop() public hasNoBalance {
        // Update the balance before making any external call.
        tokenBalance[msg.sender] = 20;

        // Revert the balance update if token verification fails.
        require(
            keccak256(abi.encodePacked(name)) ==
            Bank(msg.sender).supportsToken()
        );
    }

    modifier hasNoBalance() {
        require(tokenBalance[msg.sender] == 0);
        _;
    }
}

contract Bank {
    function supportsToken() external pure returns (bytes32) {
        return keccak256(abi.encodePacked("Nu Token"));
    }
}