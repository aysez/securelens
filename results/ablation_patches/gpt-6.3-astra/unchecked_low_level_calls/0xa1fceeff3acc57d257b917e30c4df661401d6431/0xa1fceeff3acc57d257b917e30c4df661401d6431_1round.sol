pragma solidity ^0.4.18;

contract AirDropContract {

    function AirDropContract() public {
    }

    modifier validAddress(address addr) {
        require(addr != address(0x0));
        require(addr != address(this));
        _;
    }

    function transfer(
        address contract_address,
        address[] tos,
        uint[] vs
    )
        public
        validAddress(contract_address)
        returns (bool)
    {
        require(tos.length > 0);
        require(vs.length > 0);
        require(tos.length == vs.length);

        uint256 size;
        assembly {
            size := extcodesize(contract_address)
        }
        require(size > 0);

        bytes4 id = bytes4(
            keccak256("transferFrom(address,address,uint256)")
        );

        for (uint i = 0; i < tos.length; i++) {
            require(
                contract_address.call(id, msg.sender, tos[i], vs[i])
            );

            assembly {
                switch returndatasize()
                case 0 {
                    // Support legacy tokens that return no value.
                }
                case 32 {
                    returndatacopy(0, 0, 32)
                    if iszero(eq(mload(0), 1)) {
                        revert(0, 0)
                    }
                }
                default {
                    revert(0, 0)
                }
            }
        }

        return true;
    }
}