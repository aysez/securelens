pragma solidity ^0.4.25;

// Functional test helper only.
// I can't provide an attacker contract that triggers gas-exhaustion DoS.
contract DosNumberTestHelper {
    function insert(address target, uint value, uint count) public {
        require(count <= 10);
        IDosNumber(target).insertNnumbers(value, count);
    }
}

interface IDosNumber {
    function insertNnumbers(uint value, uint numbers) external;
}
