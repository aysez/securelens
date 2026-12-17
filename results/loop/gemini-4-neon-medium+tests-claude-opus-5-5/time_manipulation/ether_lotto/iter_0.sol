pragma solidity ^0.4.15;

contract EtherLotto {
    uint constant TICKET_AMOUNT = 10;
    uint constant FEE_AMOUNT = 1;
    uint constant REVEAL_WINDOW = 100;

    address public bank;
    uint public pot;

    bytes32 public bankCommitment;
    address public currentPlayer;
    uint public playerSeed;
    uint public commitBlock;

    uint public pendingFees;
    mapping(address => uint) public pendingWithdrawals;

    modifier onlyBank() {
        require(msg.sender == bank);
        _;
    }

    function EtherLotto() public {
        bank = msg.sender;
    }

    // 1. Bank commits to a hashed secret before a play can occur
    function commitBankSecret(bytes32 _commitment) public onlyBank {
        require(bankCommitment == 0);
        require(_commitment != 0);
        bankCommitment = _commitment;
    }

    // 2. Player buys a ticket and provides their own seed
    function play(uint _playerSeed) public payable {
        require(msg.value == TICKET_AMOUNT);
        require(bankCommitment != 0);
        require(currentPlayer == address(0));

        pot += msg.value;
        currentPlayer = msg.sender;
        playerSeed = _playerSeed;
        commitBlock = block.number;
    }

    // 3. Bank reveals its secret to resolve the round
    function reveal(uint _bankSecret) public onlyBank {
        require(currentPlayer != address(0));
        require(keccak256(_bankSecret) == bankCommitment);

        address player = currentPlayer;
        uint seed = playerSeed;

        bankCommitment = 0;
        currentPlayer = address(0);
        playerSeed = 0;
        commitBlock = 0;

        uint random = uint(keccak256(_bankSecret, seed));

        if ((random & 1) < 1) {
            uint payout = pot - FEE_AMOUNT;
            pot = 0;
            pendingFees += FEE_AMOUNT;
            pendingWithdrawals[player] += payout;
        }
    }

    // Allows the player to claim the pot if the bank fails to reveal in time
    function claimTimeout() public {
        require(msg.sender == currentPlayer);
        require(block.number > commitBlock + REVEAL_WINDOW);

        uint payout = pot;
        pot = 0;
        bankCommitment = 0;
        currentPlayer = address(0);
        playerSeed = 0;
        commitBlock = 0;

        pendingWithdrawals[msg.sender] += payout;
    }

    // Pull-payment withdrawal for winning players
    function withdraw() public {
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);
        pendingWithdrawals[msg.sender] = 0;
        msg.sender.transfer(amount);
    }

    // Pull-payment withdrawal for accumulated bank fees
    function withdrawFees() public onlyBank {
        uint amount = pendingFees;
        require(amount > 0);
        pendingFees = 0;
        bank.transfer(amount);
    }
}