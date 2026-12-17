pragma solidity ^0.4.19;

contract PrivateBank
{
    mapping (address => uint) public balances;
    
    uint public MinDeposit = 1 ether;
    
    Log TransferLog;
    
    function PrivateBank(address _log)
    public
    {
        TransferLog = Log(_log);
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
    public
    {
        if(_am<=balances[msg.sender])
        {
            // Effects first: debit balance BEFORE the external call,
            // so any re-entrant call sees the already-reduced balance.
            balances[msg.sender]-=_am;

            // Interaction
            if(msg.sender.call.value(_am)())
            {
                TransferLog.AddMessage(msg.sender,_am,"CashOut");
            }
            else
            {
                // Transfer failed: restore the balance (same net effect
                // as the original contract, where nothing changed on failure).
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