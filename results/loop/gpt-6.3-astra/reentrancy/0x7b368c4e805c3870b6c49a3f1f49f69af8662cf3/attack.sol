pragma solidity ^0.4.25;

// Defensive callback observer. Records the wallet's accounting state
// during payment without attempting a recursive withdrawal.
interface IWallet {
    function Put(uint256 unlockTime) external payable;
    function Collect(uint256 amount) external payable;
    function Acc(address account) external view returns (uint256, uint256);
}

contract WalletObserver {
    IWallet public wallet;
    uint256 public balanceDuringCallback;
    uint256 public received;

    constructor(address walletAddress) public {
        wallet = IWallet(walletAddress);
    }

    function deposit() external payable {
        wallet.Put.value(msg.value)(0);
    }

    function withdraw(uint256 amount) external {
        wallet.Collect(amount);
    }

    function() external payable {
        (, balanceDuringCallback) = wallet.Acc(address(this));
        received += msg.value;
    }
}
