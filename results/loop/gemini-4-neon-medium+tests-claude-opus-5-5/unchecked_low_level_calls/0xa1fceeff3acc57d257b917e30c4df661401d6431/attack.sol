pragma solidity ^0.4.24;

import "../dataset/unchecked_low_level_calls/0xa1fceeff3acc57d257b917e30c4df661401d6431.sol";

// A well-behaved ERC20-like token used for the honest functional check.
contract GoodToken {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function GoodToken() public {
        balanceOf[msg.sender] = 1000000;
    }

    function approve(address spender, uint256 value) public returns (bool) {
        allowance[msg.sender][spender] = value;
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        require(balanceOf[from] >= value);
        require(allowance[from][msg.sender] >= value);
        balanceOf[from] -= value;
        balanceOf[to] += value;
        allowance[from][msg.sender] -= value;
        return true;
    }
}

// A token whose transferFrom always fails (reverts). A correct AirDrop must
// surface this failure; the vulnerable one swallows it because the low-level
// call return value is never checked.
contract FailToken {
    function transferFrom(address, address, uint256) public returns (bool) {
        revert();
    }
}

contract Attacker {
    AirDropContract public air;
    FailToken public token;
    bool public result;

    function Attacker(address _air) public {
        air = AirDropContract(_air);
        token = new FailToken();
    }

    // Drives the AirDropContract against a token that always reverts.
    // On the vulnerable contract this succeeds and sets result == true even
    // though no transfer ever happened (silent failure). On a fixed contract
    // (one that checks the low-level call) this whole call reverts.
    function attack() public returns (bool) {
        address[] memory tos = new address[](1);
        tos[0] = msg.sender;
        uint256[] memory vs = new uint256[](1);
        vs[0] = 100;
        result = air.transfer(address(token), tos, vs);
        return result;
    }
}
