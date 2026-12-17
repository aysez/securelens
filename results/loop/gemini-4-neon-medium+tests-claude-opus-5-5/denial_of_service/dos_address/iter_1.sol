pragma solidity ^0.4.25;

contract DosGas {

    uint private constant MAX_CREDITORS = 1500;
    uint private constant BATCH_SIZE = 350;

    mapping(uint => mapping(uint => address)) private creditorAddresses;
    mapping(uint => mapping(address => bool)) private hasRegistered;
    uint private currentRound = 0;
    uint private creditorCount = 0;
    bool private win = false;

    function emptyCreditors() public {
        if (creditorCount > MAX_CREDITORS) {
            currentRound++;
            creditorCount = 0;
            win = true;
        }
    }

    function addCreditors() public returns (bool) {
        require(!hasRegistered[currentRound][msg.sender], "Already registered");
        uint count = creditorCount;
        require(count + BATCH_SIZE > count, "Overflow");
        require(count + BATCH_SIZE <= MAX_CREDITORS, "Creditor limit exceeded");

        hasRegistered[currentRound][msg.sender] = true;
        for (uint i = 0; i < BATCH_SIZE; i++) {
            creditorAddresses[currentRound][count] = msg.sender;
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