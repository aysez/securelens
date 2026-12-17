pragma solidity ^0.4.24;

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
    event RequestInfo(uint64 id, uint8 requestType, address requester, uint fee, address callbackAddr, bytes32 paramsHash, uint timestamp, bytes32[] requestData);
    event DeliverInfo(uint64 requestId, uint fee, uint gasPrice, uint gasLeft, uint callbackGas, bytes32 paramsHash, uint64 error, bytes32 respData);
    event Cancel(uint64 requestId, address canceller, address requester, uint fee, int flag);
    event PaymentFailed(address recipient, uint amount);
    event CallbackResult(uint64 requestId, bool success);

    address public constant SGX_ADDRESS = 0x18513702cCd928F2A3eb63d900aDf03c9cc81593;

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

    // Pull-payment fallback for payments that could not be pushed
    mapping(address => uint) public pendingWithdrawals;
    uint public totalPending;
    bool private pendingLock;

    function () public {}

    constructor() public {
        requestCnt = 1;
        requests[0].requester = msg.sender;
        killswitch = false;
        unrespondedCnt = 0;
        externalCallFlag = false;
    }

    function upgrade(address newAddr) public {
        if (msg.sender == requests[0].requester && unrespondedCnt == 0) {
            newVersion = -int(uint(newAddr));
            killswitch = true;
            emit Upgrade(newAddr);
        }
    }

    function reset(uint price, uint minGas, uint cancellationGas) public {
        if (msg.sender == requests[0].requester && unrespondedCnt == 0) {
            GAS_PRICE = price;
            MIN_FEE = price * minGas;
            CANCELLATION_FEE = price * cancellationGas;
            emit Reset(GAS_PRICE, MIN_FEE, CANCELLATION_FEE);
        }
    }

    function suspend() public {
        if (msg.sender == requests[0].requester) {
            killswitch = true;
        }
    }

    function restart() public {
        if (msg.sender == requests[0].requester && newVersion == 0) {
            killswitch = false;
        }
    }

    function withdraw() public {
        if (msg.sender == requests[0].requester && unrespondedCnt == 0) {
            uint amount = address(this).balance - totalPending;
            // checked low-level call (same semantics as original, result enforced)
            if (!requests[0].requester.call.value(amount)()) {
                revert();
            }
        }
    }

    function withdrawPending() public {
        require(!pendingLock);
        uint amount = pendingWithdrawals[msg.sender];
        require(amount > 0);
        pendingWithdrawals[msg.sender] = 0;
        totalPending -= amount;
        pendingLock = true;
        bool ok = msg.sender.call.value(amount)();
        pendingLock = false;
        require(ok);
    }

    function request(uint8 requestType, address callbackAddr, bytes4 callbackFID, uint timestamp, bytes32[] requestData)
        public payable returns (int)
    {
        if (externalCallFlag) {
            revert();
        }

        if (killswitch) {
            externalCallFlag = true;
            if (!msg.sender.call.value(msg.value)()) {
                revert();
            }
            externalCallFlag = false;
            return newVersion;
        }

        if (msg.value < MIN_FEE) {
            externalCallFlag = true;
            if (!msg.sender.call.value(msg.value)()) {
                revert();
            }
            externalCallFlag = false;
            return FAIL_FLAG;
        }

        uint64 requestId = requestCnt;
        requestCnt++;
        unrespondedCnt++;

        bytes32 paramsHash = keccak256(abi.encodePacked(requestType, requestData));
        requests[requestId].requester = msg.sender;
        requests[requestId].fee = msg.value;
        requests[requestId].callbackAddr = callbackAddr;
        requests[requestId].callbackFID = callbackFID;
        requests[requestId].paramsHash = paramsHash;

        emit RequestInfo(requestId, requestType, msg.sender, msg.value, callbackAddr, paramsHash, timestamp, requestData);
        return requestId;
    }

    function deliver(uint64 requestId, bytes32 paramsHash, uint64 error, bytes32 respData) public {
        if (msg.sender != SGX_ADDRESS ||
            requestId <= 0 ||
            requests[requestId].requester == 0 ||
            requests[requestId].fee == DELIVERED_FEE_FLAG) {
            return;
        }

        uint fee = requests[requestId].fee;
        if (requests[requestId].paramsHash != paramsHash) {
            return;
        } else if (fee == CANCELLED_FEE_FLAG) {
            requests[requestId].fee = DELIVERED_FEE_FLAG;
            unrespondedCnt--;
            if (!SGX_ADDRESS.send(CANCELLATION_FEE)) {
                _creditPending(SGX_ADDRESS, CANCELLATION_FEE);
            }
            return;
        }

        requests[requestId].fee = DELIVERED_FEE_FLAG;
        unrespondedCnt--;

        if (error < 2) {
            if (!SGX_ADDRESS.send(fee)) {
                _creditPending(SGX_ADDRESS, fee);
            }
        } else {
            address requester = requests[requestId].requester;
            externalCallFlag = true;
            bool refunded = requester.call.gas(2300).value(fee)();
            externalCallFlag = false;
            if (!refunded) {
                _creditPending(requester, fee);
            }
        }

        uint callbackGas = 0;
        if (tx.gasprice > 0 && fee > MIN_FEE) {
            callbackGas = (fee - MIN_FEE) / tx.gasprice;
        }
        emit DeliverInfo(requestId, fee, tx.gasprice, gasleft(), callbackGas, paramsHash, error, respData);

        uint gasLeft = gasleft();
        if (gasLeft < 5000) {
            callbackGas = 0;
        } else if (callbackGas > gasLeft - 5000) {
            callbackGas = gasLeft - 5000;
        }

        externalCallFlag = true;
        bool ok = requests[requestId].callbackAddr.call.gas(callbackGas)(
            abi.encodeWithSelector(requests[requestId].callbackFID, requestId, error, respData)
        );
        externalCallFlag = false;

        // Result is checked; a failing user callback must not block the oracle's delivery.
        emit CallbackResult(requestId, ok);
    }

    function cancel(uint64 requestId) public returns (int) {
        if (externalCallFlag) {
            revert();
        }

        if (killswitch) {
            return 0;
        }

        uint fee = requests[requestId].fee;
        if (requests[requestId].requester == msg.sender &&
            fee != CANCELLED_FEE_FLAG &&
            fee != DELIVERED_FEE_FLAG &&
            fee >= CANCELLATION_FEE) {

            requests[requestId].fee = CANCELLED_FEE_FLAG;
            externalCallFlag = true;
            if (!msg.sender.call.value(fee - CANCELLATION_FEE)()) {
                revert();
            }
            externalCallFlag = false;
            emit Cancel(requestId, msg.sender, requests[requestId].requester, requests[requestId].fee, 1);
            return SUCCESS_FLAG;
        } else {
            emit Cancel(requestId, msg.sender, requests[requestId].requester, fee, -1);
            return FAIL_FLAG;
        }
    }

    function _creditPending(address who, uint amount) internal {
        pendingWithdrawals[who] += amount;
        totalPending += amount;
        emit PaymentFailed(who, amount);
    }
}