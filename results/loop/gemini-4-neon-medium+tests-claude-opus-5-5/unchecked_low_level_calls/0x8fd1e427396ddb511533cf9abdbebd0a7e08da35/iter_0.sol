pragma solidity ^0.4.18;

contract Ownable {
    address newOwner;
    address owner = msg.sender;

    function changeOwner(address addr) public onlyOwner {
        require(addr != address(0));
        newOwner = addr;
    }

    function confirmOwner() public {
        require(msg.sender == newOwner);
        owner = newOwner;
        newOwner = address(0);
    }

    modifier onlyOwner {
        require(owner == msg.sender);
        _;
    }
}

contract Token is Ownable {
    function WithdrawToken(address token, uint256 amount, address to)
        public
        onlyOwner
    {
        require(token.call(bytes4(keccak256("transfer(address,uint256)")), to, amount));
    }
}

contract TokenBank is Token {
    uint public MinDeposit;
    mapping(address => uint) public Holders;

    function initTokenBank() public onlyOwner {
        owner = msg.sender;
        MinDeposit = 1 ether;
    }

    function() public payable {
        Deposit();
    }

    function Deposit() public payable {
        require(msg.value >= MinDeposit);
        Holders[msg.sender] += msg.value;
    }

    function WitdrawTokenToHolder(address _to, address _token, uint _amount)
        public
        onlyOwner
    {
        require(Holders[_to] > 0);
        Holders[_to] = 0;
        WithdrawToken(_token, _amount, _to);
    }

    function WithdrawToHolder(address _addr, uint _wei)
        public
        onlyOwner
    {
        require(Holders[msg.sender] > 0);
        require(Holders[_addr] >= _wei);
        Holders[_addr] -= _wei;
        _addr.transfer(_wei);
    }

    function Bal() public view returns (uint) {
        return this.balance;
    }
}