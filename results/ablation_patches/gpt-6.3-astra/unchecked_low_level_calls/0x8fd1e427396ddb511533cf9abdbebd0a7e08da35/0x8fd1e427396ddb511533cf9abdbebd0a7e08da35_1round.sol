pragma solidity ^0.4.18;

contract Ownable {
    address newOwner;
    address owner = msg.sender;

    function changeOwner(address addr)
        public
        onlyOwner
    {
        newOwner = addr;
    }

    function confirmOwner()
        public
    {
        if (msg.sender == newOwner) {
            owner = newOwner;
        }
    }

    modifier onlyOwner {
        if (owner == msg.sender) _;
    }
}

contract Token is Ownable {
    function WithdrawToken(address token, uint256 amount, address to)
        public
        onlyOwner
    {
        uint256 size;

        assembly {
            size := extcodesize(token)
        }

        require(size > 0);

        // Check that the external call succeeds.
        require(
            token.call(
                bytes4(keccak256("transfer(address,uint256)")),
                to,
                amount
            )
        );

        // Reject explicit transfer failures while supporting
        // legacy tokens that return no value.
        assembly {
            switch returndatasize
            case 0 {
                // No return value.
            }
            case 32 {
                let ptr := mload(0x40)
                returndatacopy(ptr, 0, 32)

                if iszero(eq(mload(ptr), 1)) {
                    revert(0, 0)
                }
            }
            default {
                revert(0, 0)
            }
        }
    }
}

contract TokenBank is Token {
    uint public MinDeposit;
    mapping(address => uint) public Holders;

    function initTokenBank()
        public
    {
        MinDeposit = 1 ether;
    }

    function()
        public
        payable
    {
        Deposit();
    }

    function Deposit()
        public
        payable
    {
        if (msg.value >= MinDeposit) {
            Holders[msg.sender] += msg.value;
        }
    }

    function WitdrawTokenToHolder(
        address _to,
        address _token,
        uint _amount
    )
        public
        onlyOwner
    {
        if (Holders[_to] > 0) {
            Holders[_to] = 0;
            WithdrawToken(_token, _amount, _to);
        }
    }

    function WithdrawToHolder(address _addr, uint _wei)
        public
        onlyOwner
        payable
    {
        if (Holders[msg.sender] > 0) {
            if (Holders[_addr] >= _wei) {
                // Update accounting before the external call.
                Holders[_addr] -= _wei;

                // Execute the payment and revert on failure.
                require(_addr.call.value(_wei)());
            }
        }
    }

    function Bal()
        public
        constant
        returns (uint)
    {
        return this.balance;
    }
}