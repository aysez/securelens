pragma solidity ^0.4.25;

contract DosGas {

    // Epoch-based storage: each "reset" moves to a fresh epoch, so clearing the
    // list is O(1) instead of an O(n) storage wipe that can exceed the block gas limit.
    mapping(uint256 => mapping(uint256 => address)) private creditorAddresses;
    uint256 private epoch;
    uint256 private creditorCount;

    bool win = false;

    function emptyCreditors() public {
        // Same condition as the original (strictly greater than 1500)
        if (creditorCount > 1500) {
            // O(1) reset: constant gas regardless of how many creditors exist
            epoch++;
            creditorCount = 0;
            win = true;
        }
    }

    function addCreditors() public returns (bool) {
        // Same behaviour as the original: always appends 350 entries (constant gas per call)
        uint256 base = creditorCount;
        for (uint256 i = 0; i < 350; i++) {
            creditorAddresses[epoch][base + i] = msg.sender;
        }
        creditorCount = base + 350;
        return true;
    }

    function iWin() public view returns (bool) {
        return win;
    }

    function numberCreditors() public view returns (uint) {
        return creditorCount;
    }
}