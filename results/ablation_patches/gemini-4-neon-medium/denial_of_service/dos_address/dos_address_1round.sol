pragma solidity ^0.4.25;

contract DosGas {

    mapping(uint => mapping(uint => address)) private creditorAddresses;
    uint private currentRound = 0;
    uint private creditorCount = 0;
    bool private win = false;

    function emptyCreditors() public {
        if (creditorCount > 1500) {
            currentRound++;
            creditorCount = 0;
            win = true;
        }
    }

    function addCreditors() public returns (bool) {
        uint round = currentRound;
        uint count = creditorCount;
        require(count + 350 > count);
        for (uint i = 0; i < 350; i++) {
            creditorAddresses[round][count] = msg.sender;
            count++;
        }
        creditorCount = count;
        return true;
    }

    function iWin() public view returns (bool) {
        return win;
    }

    function numberCreditors() public view returns (uint) {
        return creditorCount;
    }
}