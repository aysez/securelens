pragma solidity ^0.4.26;

contract TownCrier {
    struct Request {
        address requester;
        uint fee;
        address callbackAddr;
        bytes4 callbackFID;
        bytes32 paramsHash;
    }

    event Upgrade(address newAddr);
    event Reset(uint gas_price, uint min_fee, uint cancellation_fee);

    event RequestInfo(
        uint64 id,
        uint8 requestType,
        address requester,
        uint fee,
        address callbackAddr,
        bytes32 paramsHash,
        uint timestamp,
        bytes32[] requestData
    );

    event DeliverInfo(
        uint64 requestId,
        uint fee,
        uint gasPrice,
        uint gasLeft,
        uint callbackGas,
        bytes32 paramsHash,
        uint64 error,
        bytes32 respData
    );

    event Cancel(
        uint64 requestId,
        address canceller,
        address requester,
        uint fee,
        int flag
    );

    event CallbackFailed(uint64 indexed requestId);
    event PaymentCredited(address indexed recipient, uint amount);
    event PaymentWithdrawn(address indexed recipient, uint amount);

    address public constant SGX_ADDRESS =
        0x18513702cCd928F2A3eb63d900aDf03c9cc81593;

    uint public GAS_PRICE = 5 * 10**10;
    uint public MIN_FEE = 30000 * GAS_PRICE;
    uint public CANCELLATION_FEE = 25000 * GAS_PRICE;

    uint public constant CANCELLED_FEE_FLAG = 1;
    uint public constant DELIVERED_FEE_FLAG = 0;

    int public constant FAIL_FLAG = -2 ** 250;
    int public constant SUCCESS_FLAG = 1;

    bool public killswitch;
    bool public externalCallFlag;

    uint64 public requestCnt;
    uint64 public unrespondedCnt;

    Request[2**64] public requests;

    int public newVersion = 0;

    // Pull-payment accounting.
    mapping(address => uint) public pendingPayments;
    uint public totalPendingPayments;

    modifier onlyOwner() {
        require(msg.sender == requests[0].requester);
        _;
    }

    // Shared lock protects against cross-function reentrancy.
    modifier nonReentrant() {
        require(!externalCallFlag);
        externalCallFlag = true;
        _;
        externalCallFlag = false;
    }

    constructor() public {
        requestCnt = 1;
        requests[0].requester = msg.sender;
        killswitch = false;
        unrespondedCnt = 0;
        externalCallFlag = false;
    }

    function() external {
        revert();
    }

    function upgrade(address newAddr)
        public
        onlyOwner
        nonReentrant
    {
        require(unrespondedCnt == 0);
        require(newAddr != address(0));

        newVersion = -int(newAddr);
        killswitch = true;

        emit Upgrade(newAddr);
    }

    function reset(
        uint price,
        uint minGas,
        uint cancellationGas
    )
        public
        onlyOwner
        nonReentrant
    {
        require(unrespondedCnt == 0);
        require(price > 0);
        require(minGas > 0);
        require(cancellationGas <= minGas);

        // Prevent multiplication overflow.
        require(minGas <= uint(-1) / price);

        uint minimumFee = price * minGas;

        // Prevent valid fees from colliding with status flags.
        require(minimumFee > CANCELLED_FEE_FLAG);

        GAS_PRICE = price;
        MIN_FEE = minimumFee;
        CANCELLATION_FEE = price * cancellationGas;

        emit Reset(GAS_PRICE, MIN_FEE, CANCELLATION_FEE);
    }

    function suspend()
        public
        onlyOwner
        nonReentrant
    {
        killswitch = true;
    }

    function restart()
        public
        onlyOwner
        nonReentrant
    {
        require(newVersion == 0);

        killswitch = false;
    }

    function withdraw()
        public
        onlyOwner
        nonReentrant
    {
        require(unrespondedCnt == 0);

        // Protect funds owed to users and the SGX address.
        require(address(this).balance >= totalPendingPayments);

        uint amount = address(this).balance - totalPendingPayments;

        require(amount > 0);
        require(msg.sender.call.value(amount)());
    }

    // Record payments without executing external recipient code.
    function creditPayment(address recipient, uint amount)
        internal
    {
        if (amount == 0) {
            return;
        }

        require(recipient != address(0));

        require(
            pendingPayments[recipient] <= uint(-1) - amount
        );

        require(
            totalPendingPayments <= uint(-1) - amount
        );

        pendingPayments[recipient] += amount;
        totalPendingPayments += amount;

        emit PaymentCredited(recipient, amount);
    }

    // Recipients withdraw their own payments.
    function withdrawPayment()
        public
        nonReentrant
    {
        uint amount = pendingPayments[msg.sender];

        require(amount > 0);
        require(totalPendingPayments >= amount);

        // Effects before interaction.
        pendingPayments[msg.sender] = 0;
        totalPendingPayments -= amount;

        // Reverting restores the payment if the transfer fails.
        require(msg.sender.call.value(amount)());

        emit PaymentWithdrawn(msg.sender, amount);
    }

    function request(
        uint8 requestType,
        address callbackAddr,
        bytes4 callbackFID,
        uint timestamp,
        bytes32[] requestData
    )
        public
        payable
        nonReentrant
        returns (int)
    {
        if (killswitch) {
            creditPayment(msg.sender, msg.value);
            return newVersion;
        }

        if (msg.value < MIN_FEE) {
            creditPayment(msg.sender, msg.value);
            return FAIL_FLAG;
        }

        require(requestCnt < uint64(-1));
        require(unrespondedCnt < uint64(-1));

        uint64 requestId = requestCnt;

        requestCnt++;
        unrespondedCnt++;

        bytes32 paramsHash = keccak256(
            abi.encodePacked(requestType, requestData)
        );

        requests[requestId] = Request({
            requester: msg.sender,
            fee: msg.value,
            callbackAddr: callbackAddr,
            callbackFID: callbackFID,
            paramsHash: paramsHash
        });

        emit RequestInfo(
            requestId,
            requestType,
            msg.sender,
            msg.value,
            callbackAddr,
            paramsHash,
            timestamp,
            requestData
        );

        return int(requestId);
    }

    function deliver(
        uint64 requestId,
        bytes32 paramsHash,
        uint64 error,
        bytes32 respData
    )
        public
        nonReentrant
    {
        require(msg.sender == SGX_ADDRESS);
        require(requestId > 0);

        Request storage req = requests[requestId];

        require(req.requester != address(0));
        require(req.fee != DELIVERED_FEE_FLAG);
        require(req.paramsHash == paramsHash);
        require(unrespondedCnt > 0);

        uint fee = req.fee;

        // Finalize request state before any external interaction.
        req.fee = DELIVERED_FEE_FLAG;
        unrespondedCnt--;

        if (fee == CANCELLED_FEE_FLAG) {
            creditPayment(SGX_ADDRESS, CANCELLATION_FEE);
            return;
        }

        require(fee >= MIN_FEE);

        if (error < 2) {
            creditPayment(SGX_ADDRESS, fee);
        } else {
            creditPayment(req.requester, fee);
        }

        executeCallback(
            requestId,
            fee,
            paramsHash,
            error,
            respData
        );
    }

    function executeCallback(
        uint64 requestId,
        uint fee,
        bytes32 paramsHash,
        uint64 error,
        bytes32 respData
    )
        internal
    {
        Request storage req = requests[requestId];

        // Avoid division by zero on zero-gas-price transactions.
        uint gasPrice = tx.gasprice;

        if (gasPrice == 0) {
            gasPrice = GAS_PRICE;
        }

        uint callbackGas = (fee - MIN_FEE) / gasPrice;

        emit DeliverInfo(
            requestId,
            fee,
            tx.gasprice,
            gasleft(),
            callbackGas,
            paramsHash,
            error,
            respData
        );

        // Reserve gas for failure reporting and lock release.
        uint availableGas = gasleft();

        if (availableGas <= 30000) {
            emit CallbackFailed(requestId);
            return;
        }

        uint maxCallbackGas = availableGas - 30000;

        if (callbackGas > maxCallbackGas) {
            callbackGas = maxCallbackGas;
        }

        // Explicitly handle callback failure without allowing
        // a malicious callback to block request settlement.
        bool success = req.callbackAddr.call.gas(callbackGas)(
            abi.encodeWithSelector(
                req.callbackFID,
                requestId,
                error,
                respData
            )
        );

        if (!success) {
            emit CallbackFailed(requestId);
        }
    }

    function cancel(uint64 requestId)
        public
        nonReentrant
        returns (int)
    {
        if (killswitch) {
            return 0;
        }

        Request storage req = requests[requestId];
        uint fee = req.fee;

        if (
            requestId == 0 ||
            req.requester != msg.sender ||
            fee == DELIVERED_FEE_FLAG ||
            fee == CANCELLED_FEE_FLAG ||
            fee < CANCELLATION_FEE
        ) {
            emit Cancel(
                requestId,
                msg.sender,
                req.requester,
                fee,
                -1
            );

            return FAIL_FLAG;
        }

        // Mark the request cancelled before crediting its refund.
        req.fee = CANCELLED_FEE_FLAG;

        uint refund = fee - CANCELLATION_FEE;

        creditPayment(msg.sender, refund);

        emit Cancel(
            requestId,
            msg.sender,
            req.requester,
            refund,
            SUCCESS_FLAG
        );

        return SUCCESS_FLAG;
    }
}