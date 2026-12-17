pragma solidity ^0.4.25;

contract DosOneFunc {

    address[5] private batchSenders;
    uint256 private count;

    function ifillArray() public returns (bool) {
        if (count >= 1500) {
            count = 0;
            return false;
        }

        batchSenders[count / 350] = msg.sender;
        count += 350;
        return true;
    }
}