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

    event Reset(
        uint gas_price,
        uint min_fee,
        uint cancellation_fee
    );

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

    mapping(address => uint) public pendingPayments;
    uint public totalPendingPayments;

    // Keep request status separate from fee values so that
    // legitimate fees cannot be confused with status flags.
    enum RequestStatus {
        None,
        Pending,
        Cancelled,
        Delivered
    }

    mapping(uint64 => RequestStatus) private requestStatus;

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
    }

    function upgrade(address newAddr)
        public
        nonReentrant
    {
        if (
            msg.sender == requests[0].requester &&
            unrespondedCnt == 0
        ) {
            newVersion = -int(newAddr);
            killswitch = true;

            emit Upgrade(newAddr);
        }
    }

    function reset(
        uint price,
        uint minGas,
        uint cancellationGas
    )
        public
        nonReentrant
    {
        if (
            msg.sender == requests[0].requester &&
            unrespondedCnt == 0
        ) {
            GAS_PRICE = price;
            MIN_FEE = price * minGas;
            CANCELLATION_FEE = price * cancellationGas;

            emit Reset(
                GAS_PRICE,
                MIN_FEE,
                CANCELLATION_FEE
            );
        }
    }

    function suspend()
        public
        nonReentrant
    {
        if (msg.sender == requests[0].requester) {
            killswitch = true;
        }
    }

    function restart()
        public
        nonReentrant
    {
        if (
            msg.sender == requests[0].requester &&
            newVersion == 0
        ) {
            killswitch = false;
        }
    }

    function withdraw()
        public
        nonReentrant
    {
        if (
            msg.sender == requests[0].requester &&
            unrespondedCnt == 0
        ) {
            // Outstanding payment credits belong to recipients.
            require(
                address(this).balance >= totalPendingPayments
            );

            uint amount =
                address(this).balance - totalPendingPayments;

            require(msg.sender.call.value(amount)());
        }
    }

    function creditPayment(
        address recipient,
        uint amount
    )
        internal
    {
        if (amount == 0) {
            return;
        }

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

    // Preserve immediate delivery payments. If the recipient
    // rejects the transfer, retain a withdrawable credit.
    function payOrCredit(
        address recipient,
        uint amount
    )
        internal
    {
        if (amount == 0) {
            return;
        }

        if (!recipient.send(amount)) {
            creditPayment(recipient, amount);
        }
    }

    function withdrawPayment()
        public
        nonReentrant
    {
        uint amount = pendingPayments[msg.sender];

        require(amount > 0);
        require(totalPendingPayments >= amount);

        // Update accounting before transferring control.
        pendingPayments[msg.sender] = 0;
        totalPendingPayments -= amount;

        // A failed withdrawal restores the credit automatically.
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
            // Preserve the original immediate refund.
            require(msg.sender.call.value(msg.value)());

            return newVersion;
        }

        if (msg.value < MIN_FEE) {
            // Preserve the original immediate refund.
            require(msg.sender.call.value(msg.value)());

            return FAIL_FLAG;
        }

        // Prevent counter wraparound and reuse of request ID zero.
        require(requestCnt < uint64(-1));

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

        requestStatus[requestId] = RequestStatus.Pending;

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
        // Preserve the original behaviour of silently discarding
        // unauthorized, nonexistent and duplicate responses.
        if (
            msg.sender != SGX_ADDRESS ||
            requestId == 0 ||
            requests[requestId].requester == address(0)
        ) {
            return;
        }

        RequestStatus status = requestStatus[requestId];

        if (
            status != RequestStatus.Pending &&
            status != RequestStatus.Cancelled
        ) {
            return;
        }

        Request storage req = requests[requestId];

        if (req.paramsHash != paramsHash) {
            return;
        }

        uint fee = req.fee;

        // Complete state changes before any external interaction.
        requestStatus[requestId] = RequestStatus.Delivered;
        req.fee = DELIVERED_FEE_FLAG;
        unrespondedCnt--;

        if (status == RequestStatus.Cancelled) {
            // Checked cancellation-fee payment.
            payOrCredit(SGX_ADDRESS, CANCELLATION_FEE);

            return;
        }

        if (error < 2) {
            // Checked SGX payment.
            payOrCredit(SGX_ADDRESS, fee);
        } else {
            // Preserve the original refund call's gas allowance.
            // A failed refund remains recoverable.
            if (
                !req.requester.call.gas(2300).value(fee)()
            ) {
                creditPayment(req.requester, fee);
            }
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

        uint gasPrice = tx.gasprice;

        // Avoid division by zero on local networks or when
        // the configured gas price is zero.
        if (gasPrice == 0) {
            gasPrice = GAS_PRICE;
        }

        uint callbackGas = 0;

        if (gasPrice > 0 && fee >= MIN_FEE) {
            callbackGas = (fee - MIN_FEE) / gasPrice;
        }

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

        bytes memory callbackData = abi.encodeWithSelector(
            req.callbackFID,
            requestId,
            error,
            respData
        );

        address callbackAddr = req.callbackAddr;

        // Keep enough gas to record failure and release the lock.
        uint availableGas = gasleft();

        if (availableGas <= 30000) {
            emit CallbackFailed(requestId);
            return;
        }

        uint maxCallbackGas = availableGas - 30000;

        if (callbackGas > maxCallbackGas) {
            callbackGas = maxCallbackGas;
        }

        // Explicitly check the low-level callback result.
        // Callback failure must not undo request settlement.
        bool success = callbackAddr.call.gas(callbackGas)(
            callbackData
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
            req.requester == msg.sender &&
            requestStatus[requestId] == RequestStatus.Pending &&
            fee >= CANCELLATION_FEE
        ) {
            // Prevent duplicate cancellations before refunding.
            requestStatus[requestId] = RequestStatus.Cancelled;
            req.fee = CANCELLED_FEE_FLAG;

            uint refund = fee - CANCELLATION_FEE;

            // Preserve the original immediate cancellation refund.
            // Revert all cancellation effects if payment fails.
            require(msg.sender.call.value(refund)());

            // Preserve the original cancellation event semantics.
            emit Cancel(
                requestId,
                msg.sender,
                req.requester,
                req.fee,
                SUCCESS_FLAG
            );

            return SUCCESS_FLAG;
        }

        emit Cancel(
            requestId,
            msg.sender,
            req.requester,
            fee,
            -1
        );

        return FAIL_FLAG;
    }
}