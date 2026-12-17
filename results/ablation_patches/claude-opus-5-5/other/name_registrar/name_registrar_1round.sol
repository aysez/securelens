pragma solidity ^0.4.15;

// A Locked Name Registrar
contract NameRegistrar {

    bool public unlocked = false;  // registrar locked, no name updates

    struct NameRecord { // map hashes to addresses
        bytes32 name;
        address mappedAddress;
    }

    mapping(address => NameRecord) public registeredNameRecord; // records who registered names
    mapping(bytes32 => address) public resolve; // resolves hashes to addresses

    function register(bytes32 _name, address _mappedAddress) public {
        // Same check as the original contract; evaluated first (checks-effects).
        require(unlocked); // only allow registrations if contract is unlocked

        // FIX: explicit 'memory' location. Previously this was an uninitialized
        // storage pointer aliasing slot 0, so writing .name overwrote 'unlocked'.
        NameRecord memory newRecord;
        newRecord.name = _name;
        newRecord.mappedAddress = _mappedAddress;

        resolve[_name] = _mappedAddress;
        registeredNameRecord[msg.sender] = newRecord;
    }
}