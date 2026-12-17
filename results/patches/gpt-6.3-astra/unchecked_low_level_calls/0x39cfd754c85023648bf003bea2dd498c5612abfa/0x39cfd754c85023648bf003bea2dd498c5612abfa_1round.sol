pragma solidity ^0.4.18;

contract Ownable {
    address public newOwner;
    address public owner;

    function Ownable() public {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function changeOwner(address addr) public onlyOwner {
        require(addr != address(0));
        newOwner = addr;
    }

    function confirmOwner() public {
        require(msg.sender == newOwner);
        owner = newOwner;
        newOwner = address(0);
    }
}

contract ERC20 {
    function transfer(address to, uint256 amount)
        public
        returns (bool);
}

contract Token is Ownable {
    function WithdrawToken(
        address token,
        uint256 amount,
        address to
    )
        public
        onlyOwner
    {
        require(token != address(0));
        require(to != address(0));
        require(amount > 0);

        uint256 size;
        assembly {
            size := extcodesize(token)
        }
        require(size > 0);

        require(ERC20(token).transfer(to, amount));
    }
}

contract TokenBank is Token {
    uint256 public MinDeposit;
    mapping(address => uint256) public Holders;

    function TokenBank() public {
        MinDeposit = 1 ether;
    }

    function() public payable {
        Deposit();
    }

    function Deposit() public payable {
        require(msg.value > MinDeposit);

        uint256 updatedBalance = Holders[msg.sender] + msg.value;
        require(updatedBalance >= Holders[msg.sender]);

        Holders[msg.sender] = updatedBalance;
    }

    function WitdrawTokenToHolder(
        address _to,
        address _token,
        uint256 _amount
    )
        public
        onlyOwner
    {
        require(_to != address(0));
        require(Holders[_to] > 0);

        Holders[_to] = 0;

        WithdrawToken(_token, _amount, _to);
    }

    function WithdrawToHolder(address _addr, uint256 _wei)
        public
        onlyOwner
    {
        require(_addr != address(0));
        require(_wei > 0);
        require(Holders[_addr] >= _wei);
        require(address(this).balance >= _wei);

        // Update state before transferring Ether.
        Holders[_addr] -= _wei;

        // Execute the transfer and revert on failure.
        require(_addr.call.value(_wei)());
    }
}