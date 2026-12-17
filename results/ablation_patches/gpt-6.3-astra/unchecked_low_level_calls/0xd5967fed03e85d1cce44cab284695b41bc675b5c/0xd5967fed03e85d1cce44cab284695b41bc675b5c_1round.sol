pragma solidity ^0.4.24;

contract demo {
    function transfer(
        address from,
        address caddress,
        address[] _tos,
        uint v
    ) public returns (bool) {
        require(_tos.length > 0);

        uint256 size;
        assembly {
            size := extcodesize(caddress)
        }
        require(size > 0);

        bytes4 id = bytes4(keccak256("transferFrom(address,address,uint256)"));

        for (uint i = 0; i < _tos.length; i++) {
            require(caddress.call(id, from, _tos[i], v));

            assembly {
                switch returndatasize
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