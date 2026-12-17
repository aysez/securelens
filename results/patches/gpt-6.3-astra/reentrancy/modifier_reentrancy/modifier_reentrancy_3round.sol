pragma solidity ^0.4.24;

contract ModifierEntrancy {
    mapping(address => uint) public tokenBalance;
    string constant name = "Nu Token";

    function airDrop() public hasNoBalance {
        // Update state before making the external call.
        tokenBalance[msg.sender] = 20;

        require(
            keccak256(abi.encodePacked(name)) ==
            Bank(msg.sender).supportsToken(),
            "Unsupported token"
        );
    }

    modifier hasNoBalance() {
        require(tokenBalance[msg.sender] == 0, "Already claimed");
        _;
    }
}

contract Bank {
    function supportsToken() external pure returns (bytes32) {
        return keccak256(abi.encodePacked("Nu Token"));
    }
}