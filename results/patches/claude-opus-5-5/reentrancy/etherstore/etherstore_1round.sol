pragma solidity ^0.4.10;

contract EtherStore {

    uint256 public withdrawalLimit = 1 ether;
    mapping(address => uint256) public lastWithdrawTime;
    mapping(address => uint256) public balances;

    bool private locked;

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    function depositFunds() public payable nonReentrant {
        balances[msg.sender] += msg.value;
    }

    function withdrawFunds(uint256 _weiToWithdraw) public nonReentrant {
        // Checks
        require(balances[msg.sender] >= _weiToWithdraw);
        require(_weiToWithdraw <= withdrawalLimit);
        require(now >= lastWithdrawTime[msg.sender] + 1 weeks);

        // Effects (update state BEFORE the external call)
        balances[msg.sender] -= _weiToWithdraw;
        lastWithdrawTime[msg.sender] = now;

        // Interaction (external call last)
        msg.sender.transfer(_weiToWithdraw);
    }
}
```

**What changed:**

1. **Checks-Effects-Interactions.** `balances` and `lastWithdrawTime` are now updated before any ETH is sent. A re-entrant call will see the reduced balance and the new timestamp, so the `require` checks fail.
2. **`transfer` instead of `call.value()()`.** `transfer` forwards only 2300 gas, which is too little to re-enter, and it reverts automatically on failure.
3. **A `nonReentrant` mutex.** This lock covers both `withdrawFunds` and `depositFunds`, which addresses the cross-function reentrancy warning on `balances`.

**Note:** If you move to Solidity ≥0.8, prefer `(bool ok, ) = msg.sender.call{value: _weiToWithdraw}