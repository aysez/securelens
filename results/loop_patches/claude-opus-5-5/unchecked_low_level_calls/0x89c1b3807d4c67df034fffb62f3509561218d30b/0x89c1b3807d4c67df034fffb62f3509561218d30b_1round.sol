pragma solidity ^0.4.24;

contract TownCrier {
    struct Request { // the data structure for each request
        address requester;    // the address of the requester
        uint fee;             // the amount of wei the requester pays for the request
        address callbackAddr; // the address of the contract to call for delivering response
        bytes4 callbackFID;   // the specification of the callback function
        bytes32 paramsHash;   // the hash of the request parameters
    }

    event Upgrade(address newAddr);
    event Reset(uint gas_price, uint min_fee, uint cancellation_fee);
    event RequestInfo(uint64 id, uint8 requestType, address requester, uint fee, address callbackAddr, bytes32 paramsHash, uint timestamp, bytes32[] requestData);
    event DeliverInfo(uint64 requestId, uint fee, uint gasPrice, uint gasLeft, uint callbackGas, bytes32 paramsHash, uint64 error, bytes32 respData);
    event Cancel(uint64 requestId, address canceller, address requester, uint fee, int flag);

    address public constant SGX_ADDRESS = 0x18513702cCd928F2A3eb63d900aDf03c9cc81593;

    uint public GAS_PRICE = 5 * 10**10;
    uint public MIN_FEE = 30000 * GAS_PRICE;
    uint public CANCELLATION_FEE = 25000 * GAS_PRICE;

    uint public constant CANCELLED_FEE_FLAG = 1;
    uint public constant DELIVERED_FEE_FLAG = 0;
    int public constant FAIL_FLAG = -2 ** 250;
    int public constant SUCCESS_FLAG = 1;

    bool public killswitch;

    bool public externalCallFlag; // reentrancy mutex

    uint64 public requestCnt;
    uint64 public unrespondedCnt;
    Request[2**64] public requests;

    int public newVersion = 0;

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
        require(!externalCallFlag);
        if (msg.sender == requests[0].requester && unrespondedCnt == 0) {
            // transfer() reverts on failure
            requests[0].requester.transfer(address(this).balance);
        }
    }

    function request(uint8 requestType, address callbackAddr, bytes4 callbackFID, uint timestamp, bytes32[] requestData)
        public payable returns (int)
    {
        require(!externalCallFlag);

        if (killswitch) {
            msg.sender.transfer(msg.value); // reverts on failure
            return newVersion;
        }

        if (msg.value < MIN_FEE) {
            msg.sender.transfer(msg.value); // reverts on failure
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
        require(!externalCallFlag);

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
            // Effects first
            requests[requestId].fee = DELIVERED_FEE_FLAG;
            unrespondedCnt--;
            // Checked interaction: revert everything if the payment fails
            require(SGX_ADDRESS.send(CANCELLATION_FEE));
            return;
        }

        // Effects first
        requests[requestId].fee = DELIVERED_FEE_FLAG;
        unrespondedCnt--;

        if (error < 2) {
            // Pay SGX for its delivery; revert if it fails
            require(SGX_ADDRESS.send(fee));
        } else {
            // Error in TC: refund the requester. If the refund fails the whole
            // delivery reverts, so the request is NOT marked delivered and the
            // requester's funds are not silently lost (they can still cancel()).
            require(requests[requestId].requester.send(fee));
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

        // Lock the contract while the arbitrary callback runs; check its result.
        externalCallFlag = true;
        bool ok = requests[requestId].callbackAddr.call.gas(callbackGas)(
            requests[requestId].callbackFID, requestId, error, respData
        );
        externalCallFlag = false;
        require(ok);
    }

    function cancel(uint64 requestId) public returns (int) {
        require(!externalCallFlag);

        if (killswitch) {
            return 0;
        }

        uint fee = requests[requestId].fee;
        if (requests[requestId].requester == msg.sender &&
            fee != CANCELLED_FEE_FLAG &&
            fee != DELIVERED_FEE_FLAG &&
            fee >= CANCELLATION_FEE) {

            // Effects before interaction
            requests[requestId].fee = CANCELLED_FEE_FLAG;
            emit Cancel(requestId, msg.sender, requests[requestId].requester, CANCELLED_FEE_FLAG, 1);

            // transfer(): 2300 gas stipend, reverts (rolling back the cancel) on failure
            msg.sender.transfer(fee - CANCELLATION_FEE);
            return SUCCESS_FLAG;
        } else {
            emit Cancel(requestId, msg.sender, requests[requestId].requester, fee, -1);
            return FAIL_FLAG;
        }
    }
}