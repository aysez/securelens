pragma solidity ^0.4.18;

contract Ownable
{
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
        if (msg.sender == newOwner)
        {
            owner = newOwner;
        }
    }

    modifier onlyOwner()
    {
        if (owner == msg.sender) _;
    }
}

contract Token is Ownable
{
    function WithdrawToken(address token, uint256 amount, address to)
        public
        onlyOwner
    {
        uint256 size;

        assembly
        {
            size := extcodesize(token)
        }

        // Ensure the target is a contract.
        require(size > 0);

        // Revert if the external call fails.
        require(
            token.call(
                bytes4(keccak256("transfer(address,uint256)")),
                to,
                amount
            )
        );

        // Accept tokens that return no data or explicitly return true.
        assembly
        {
            switch returndatasize
            case 0
            {
            }
            case 32
            {
                returndatacopy(0, 0, 32)
                if iszero(eq(mload(0), 1))
                {
                    revert(0, 0)
                }
            }
            default
            {
                revert(0, 0)
            }
        }
    }
}

contract TokenBank is Token
{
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
        if (msg.value > MinDeposit)
        {
            Holders[msg.sender] += msg.value;
        }
    }

    function WitdrawTokenToHolder(address _to, address _token, uint _amount)
        public
        onlyOwner
    {
        if (Holders[_to] > 0)
        {
            Holders[_to] = 0;

            // A failed transfer reverts the balance update.
            WithdrawToken(_token, _amount, _to);
        }
    }

    function WithdrawToHolder(address _addr, uint _wei)
        public
        onlyOwner
        payable
    {
        if (Holders[msg.sender] > 0)
        {
            if (Holders[_addr] >= _wei)
            {
                // Apply effects before interacting with the recipient.
                Holders[_addr] -= _wei;

                // Execute the transfer and revert on failure.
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