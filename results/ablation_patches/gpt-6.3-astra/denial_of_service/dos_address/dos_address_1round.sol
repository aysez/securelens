pragma solidity ^0.4.25;

contract DosGas {

    uint256 private creditorCount = 0;
    bool private win = false;

    function emptyCreditors() public {
        if (creditorCount > 1500) {
            creditorCount = 0;
            win = true;
        }
    }

    function addCreditors() public returns (bool) {
        creditorCount += 350;
        return true;
    }

    function iWin() public view returns (bool) {
        return win;
    }

    function numberCreditors() public view returns (uint256) {
        return creditorCount;
    }
}