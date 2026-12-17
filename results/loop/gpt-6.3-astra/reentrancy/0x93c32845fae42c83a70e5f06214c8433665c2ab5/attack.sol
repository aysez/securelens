pragma solidity ^0.4.25;

interface IWallet {
    function Put(uint256 _unlockTime) external payable;
    function Collect(uint256 _am) external payable;
    function Acc(address account)
        external view returns (uint256 unlockTime, uint256 balance);
}

// Defensive regression probe. Observes accounting during the callback
// without performing a recursive withdrawal.
contract WalletProbe {
    IWallet public wallet;
    uint256 public balanceDuringCallback;
    bool public callbackReceived;

    constructor(address target) public {
        wallet = IWallet(target);
    }

    function deposit() external payable {
        wallet.Put.value(msg.value)(0);
    }

    function withdraw(uint256 amount) external {
        wallet.Collect(amount);
    }

    function() external payable {
        if (msg.sender == address(wallet)) {
            callbackReceived = true;
            (, balanceDuringCallback) = wallet.Acc(address(this));
        }
    }
}
