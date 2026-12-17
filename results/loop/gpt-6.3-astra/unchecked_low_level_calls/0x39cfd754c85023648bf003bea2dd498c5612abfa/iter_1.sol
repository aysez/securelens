pragma solidity ^0.4.18;

contract Ownable {
    address public newOwner;
    address public owner;

    function Ownable() public {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        if (owner == msg.sender) _;
    }

    function changeOwner(address addr) public onlyOwner {
        newOwner = addr;
    }

    function confirmOwner() public {
        if (msg.sender == newOwner) {
            owner = newOwner;
            newOwner = address(0);
        }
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
        uint256 size;
        assembly {
            size := extcodesize(token)
        }
        require(size > 0);

        // Revert if the token transfer fails.
        require(ERC20(token).transfer(to, amount));
    }
}

contract TokenBank is Token {
    uint256 public MinDeposit;
    mapping(address => uint256) public Holders;

    function TokenBank() public {
        MinDeposit = 1 ether;
    }

    // Preserve the original initialization interface.
    function initTokenBank() public {
        MinDeposit = 1 ether;
    }

    function() public payable {
        Deposit();
    }

    function Deposit() public payable {
        if (msg.value > MinDeposit) {
            Holders[msg.sender] += msg.value;
        }
    }

    function WitdrawTokenToHolder(
        address _to,
        address _token,
        uint256 _amount
    )
        public
        onlyOwner
    {
        if (Holders[_to] > 0) {
            Holders[_to] = 0;

            // A failed transfer reverts the balance update.
            WithdrawToken(_token, _amount, _to);
        }
    }

    function WithdrawToHolder(address _addr, uint256 _wei)
        public
        onlyOwner
        payable
    {
        if (Holders[msg.sender] > 0) {
            if (Holders[_addr] >= _wei) {
                // Update state before the external call.
                Holders[_addr] -= _wei;

                // Execute the transfer and check its result.
                require(_addr.call.value(_wei)());
            }
        }
    }
}