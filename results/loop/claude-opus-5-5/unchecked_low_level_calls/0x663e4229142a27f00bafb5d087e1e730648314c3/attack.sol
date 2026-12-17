pragma solidity ^0.4.24;
import "../dataset/unchecked_low_level_calls/0x663e4229142a27f00bafb5d087e1e730648314c3.sol";

// Mock NFT that passes the ERC-721 interface check AND accepts ether.
// Used for the honest "functional" path.
contract MockNFTAccept {
    function supportsInterface(bytes4 _interfaceID) external view returns (bool) {
        return _interfaceID == bytes4(0x9a20483d);
    }
    function() external payable {}
}

// Mock NFT that passes the ERC-721 interface check but REJECTS ether
// (it has no payable fallback, so a plain `send` to it fails silently).
// Used to trigger the unchecked low-level call vulnerability.
contract MockNFTReject {
    function supportsInterface(bytes4 _interfaceID) external view returns (bool) {
        return _interfaceID == bytes4(0x9a20483d);
    }
    // no payable fallback: any value transfer via send() returns false
}

// Helper used to force ether into the ClockAuction (which has no payable
// fallback) via selfdestruct, so there is a balance to withdraw.
contract Feeder {
    constructor() public payable {}
    function feed(address target) public {
        selfdestruct(target);
    }
    function() external payable {}
}
