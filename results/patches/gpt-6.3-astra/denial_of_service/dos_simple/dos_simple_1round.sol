pragma solidity ^0.4.25;

contract DosOneFunc {

    address[1500] private listAddresses;
    uint256 private count;

    function ifillArray() public returns (bool) {
        if (count >= 1500) {
            count = 0;
            return false;
        }

        uint256 limit = count + 350;

        if (limit > 1500) {
            limit = 1500;
        }

        for (uint256 i = count; i < limit; i++) {
            listAddresses[i] = msg.sender;
        }

        count = limit;
        return true;
    }
}