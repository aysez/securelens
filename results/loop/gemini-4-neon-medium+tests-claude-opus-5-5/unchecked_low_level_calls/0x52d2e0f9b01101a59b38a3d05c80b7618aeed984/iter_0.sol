pragma solidity ^0.4.19;

contract Token {
    function transfer(address _to, uint _value) public returns (bool success);
    function balanceOf(address _owner) public constant returns (uint balance);
}

contract EtherGet {
    address owner;

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function EtherGet() public {
        owner = msg.sender;
    }

    function withdrawTokens(address tokenContract) public onlyOwner {
        Token tc = Token(tokenContract);
        require(tc.transfer(owner, tc.balanceOf(this)));
    }

    function withdrawEther() public onlyOwner {
        owner.transfer(this.balance);
    }

    function getTokens(uint num, address addr) public onlyOwner {
        require(addr != address(0));
        for (uint i = 0; i < num; i++) {
            require(addr.call());
        }
    }
}