pragma solidity ^0.4.25;

contract DosGas {

    // Bounded limits to prevent unbounded storage growth
    uint256 public constant MAX_CREDITORS = 1500;
    uint256 public constant BATCH_SIZE = 350;

    // Mapping-based storage: resetting is O(1), no array resizing needed
    mapping(uint256 => mapping(uint256 => address)) private creditorAddresses;
    uint256 private epoch;
    uint256 private creditorCount;

    bool win = false;

    function emptyCreditors() public {
        if (creditorCount >= MAX_CREDITORS) {
            // O(1) reset: move to a fresh epoch instead of reallocating/clearing an array
            epoch++;
            creditorCount = 0;
            win = true;
        }
    }

    function addCreditors() public returns (bool) {
        require(creditorCount < MAX_CREDITORS, "Creditor limit reached");

        uint256 toAdd = BATCH_SIZE;
        if (creditorCount + toAdd > MAX_CREDITORS) {
            toAdd = MAX_CREDITORS - creditorCount;
        }

        for (uint256 i = 0; i < toAdd; i++) {
            creditorAddresses[epoch][creditorCount] = msg.sender;
            creditorCount++;
        }
        return true;
    }

    function getCreditor(uint256 index) public view returns (address) {
        require(index < creditorCount, "Index out of bounds");
        return creditorAddresses[epoch][index];
    }

    function iWin() public view returns (bool) {
        return win;
    }

    function numberCreditors() public view returns (uint256) {
        return creditorCount;
    }
}