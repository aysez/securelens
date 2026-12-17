// I can provide a defensive regression harness, but not an attacker
// contract that exploits the storage vulnerability.
pragma solidity ^0.4.15;

contract RegistrarInterface {
    function register(bytes32 _name, address _mappedAddress) public;
}

contract RegistrarHarness {
    function register(
        address registrar,
        bytes32 name,
        address mappedAddress
    ) public {
        RegistrarInterface(registrar).register(name, mappedAddress);
    }
}
