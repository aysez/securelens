pragma solidity ^0.4.9;

contract CallbackReceiver {
    bool public received;
    uint64 public lastRequestId;
    uint64 public lastError;
    bytes32 public lastResponse;

    function callback(
        uint64 requestId,
        uint64 error,
        bytes32 response
    ) public {
        received = true;
        lastRequestId = requestId;
        lastError = error;
        lastResponse = response;
    }
}
