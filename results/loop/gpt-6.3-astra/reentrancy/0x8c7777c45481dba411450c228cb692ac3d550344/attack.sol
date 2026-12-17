pragma solidity ^0.4.24;
import "../dataset/reentrancy/0x8c7777c45481dba411450c228cb692ac3d550344.sol";

// Defensive callback observer. Records the vault's accounting state
// during payment without attempting a second withdrawal.
contract VaultObserver {
    ETH_VAULT public vault;
    uint public balanceDuringCallback;
    bool public callbackReceived;

    constructor(address _vault) public {
        vault = ETH_VAULT(_vault);
    }

    function deposit() external payable {
        vault.Deposit.value(msg.value)();
    }

    function withdraw(uint amount) external {
        vault.CashOut(amount);
    }

    function() external payable {
        callbackReceived = true;
        balanceDuringCallback = vault.balances(address(this));
    }
}
