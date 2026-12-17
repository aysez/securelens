pragma solidity ^0.4.11;

contract IntegerOverflowMappingSym1 {
    mapping(uint256 => uint256) map;

    function init(uint256 k, uint256 v) public {
        // Prevent underflow: only subtract when the stored value is large enough
        require(v <= map[k]);
        map[k] -= v;
    }
}