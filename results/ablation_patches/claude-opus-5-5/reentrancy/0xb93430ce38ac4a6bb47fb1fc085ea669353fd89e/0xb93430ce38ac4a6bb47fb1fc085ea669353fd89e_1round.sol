pragma solidity ^0.4.19;

contract PrivateBank
{
    mapping (address => uint) public balances;
        
    uint public MinDeposit = 1 ether;
    
    Log TransferLog;
    
    function PrivateBank(address _lib)
    {
        TransferLog = Log(_lib);
    }
    
    function Deposit()
    public
    payable
    {
        if(msg.value >= MinDeposit)
        {
            balances[msg.sender]+=msg.value;
            TransferLog.AddMessage(msg.sender,msg.value,"Deposit");
        }
    }
    
    function CashOut(uint _am)
    {
        if(_am<=balances[msg.sender])
        {
            // Effects: deduct BEFORE the external call (checks-effects-interactions),
            // so any re-entrant call sees the already-reduced balance.
            balances[msg.sender]-=_am;

            // Interaction
            if(msg.sender.call.value(_am)())
            {
                TransferLog.AddMessage(msg.sender,_am,"CashOut");
            }
            else
            {
                // Transfer failed: all state changes made inside the failed call
                // (including any re-entrant ones) were reverted, so restoring the
                // deducted amount reproduces the original "no-op on failure" behaviour.
                balances[msg.sender]+=_am;
            }
        }
    }
    
    function() public payable{}    
    
}

contract Log 
{
   
    struct Message
    {
        address Sender;
        string  Data;
        uint Val;
        uint  Time;
    }
    
    Message[] public History;
    
    Message LastMsg;
    
    function AddMessage(address _adr,uint _val,string _data)
    public
    {
        LastMsg.Sender = _adr;
        LastMsg.Time = now;
        LastMsg.Val = _val;
        LastMsg.Data = _data;
        History.push(LastMsg);
    }
}