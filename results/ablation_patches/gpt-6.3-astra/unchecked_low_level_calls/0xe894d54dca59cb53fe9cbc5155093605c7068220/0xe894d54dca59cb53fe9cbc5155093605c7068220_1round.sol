pragma solidity ^0.4.24;

contract airDrop {
    function transfer(
        address from,
        address caddress,
        address[] _tos,
        uint v,
        uint _decimals
    ) public returns (bool) {
        require(_tos.length > 0);

        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));
        uint _value = v * 10 ** _decimals;

        uint256 size;
        assembly {
            size := extcodesize(caddress)
        }
        require(size > 0);

        for (uint i = 0; i < _tos.length; i++) {
            require(caddress.call(id, from, _tos[i], _value));

            assembly {
                switch returndatasize
                case 0 {
                    // Support tokens that return no value.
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