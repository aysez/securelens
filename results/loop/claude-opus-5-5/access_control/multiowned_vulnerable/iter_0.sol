pragma solidity ^0.4.23;

contract MultiOwnable {
    address public root;
    mapping (address => address) public owners; // owner => parent of owner

    constructor() public {
        root = msg.sender;
        owners[root] = root;
    }

    modifier onlyOwner() {
        require(owners[msg.sender] != 0);
        _;
    }

    /**
     * Adding new owners
     * FIX: only existing owners may add new owners
     */
    function newOwner(address _owner) onlyOwner external returns (bool) {
        require(_owner != 0);
        require(owners[_owner] == 0); // prevent overwriting an existing owner
        owners[_owner] = msg.sender;
        return true;
    }

    /**
     * Deleting owners
     */
    function deleteOwner(address _owner) onlyOwner external returns (bool) {
        require(_owner != root); // root cannot be removed
        require(owners[_owner] == msg.sender || (owners[_owner] != 0 && msg.sender == root));
        owners[_owner] = 0;
        return true;
    }
}

contract TestContract is MultiOwnable {

    function withdrawAll() public onlyOwner {
        msg.sender.transfer(address(this).balance);
    }

    function() external payable {
    }
}