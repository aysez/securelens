pragma solidity ^0.4.24;

// Benign payment receiver for functional regression testing.
// I can provide defensive tests, but not an attacker contract
// designed to demonstrate a successful exploit.
contract PaymentReceiver {
    function supportsInterface(bytes4 interfaceId)
        external
        pure
        returns (bool)
    {
        return interfaceId == 0x9a20483d;
    }

    function() external payable {}
}
