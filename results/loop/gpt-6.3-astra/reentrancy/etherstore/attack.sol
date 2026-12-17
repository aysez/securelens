pragma solidity ^0.4.10;

contract EtherStoreInterface {
    function depositFunds() public payable;
    function withdrawFunds(uint256 amount) public;
    function balances(address account) public view returns (uint256);
}

contract WithdrawalProbe {
    EtherStoreInterface public store;
    uint256 public balanceDuringCallback;
    uint256 public received;

    constructor(address target) public {
        store = EtherStoreInterface(target);
    }

    function deposit() public payable {
        store.depositFunds.value(msg.value)();
    }

    function withdraw(uint256 amount) public {
        store.withdrawFunds(amount);
    }

    function() external payable {
        balanceDuringCallback = store.balances(address(this));
        received += msg.value;
    }
}
