pragma solidity ^0.4.25;

contract DosGas {

    uint256 private creditorCount = 0;
    uint256 private constant MAX_CREDITORS = 1750;
    uint256 private constant BATCH_SIZE = 350;
    bool private win = false;

    function emptyCreditors() public {
        if (creditorCount > 1500) {
            creditorCount = 0;
            win = true;
        }
    }

    function addCreditors() public returns (bool) {
        require(creditorCount <= MAX_CREDITORS - BATCH_SIZE);

        creditorCount += BATCH_SIZE;
        return true;
    }

    function iWin() public view returns (bool) {
        return win;
    }

    function numberCreditors() public view returns (uint256) {
        return creditorCount;
    }
}