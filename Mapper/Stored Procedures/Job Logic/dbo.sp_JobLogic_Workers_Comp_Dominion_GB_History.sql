CREATE PROCEDURE stage.sp_JobLogic_Workers_Comp_Dominion_GB_History
      (    
       @intClientID    as int,     
       @intJobID      as int  
      )    
  
  
AS  
  
/******************************************************************  
Purpose : This Proc will history data for Workers Comp  
   feeds for Dominion Liberty Mutual
  
Inputs  :	ClientID  
			JobID  
  
Returns :	None  
  
Authors :	Sean Macklin   30-May-2011
  
History:   
  
Notes:    
  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(500)  
  
DECLARE @vcRegValue    varchar(255)    
DECLARE @intJobRunLogID   int  

Declare @intProdJobId Int
Select @intProdJobId  = 1576
  
  
/*  
 DECLARE @intClientID  int  
 DECLARE @intJobID   int  
  
 SET  @intClientID  = 20031  
 SET  @intJobID    = 1599
*/  
  
  
SET @varStoredProc = 'sp_JobLogic_Workers_Comp_Dominion_GB_History'   
  
/******************************************************************  
  Get CurrentJobRunLogID  
*******************************************************************/  
  
SET  @varLogMsg = 'Get CurrentJobRunLogID'    
    
EXEC sp_mapGetDBRegValue @intClientID,     
       @intJobID,     
       'CurrentJobRunLogID',    
       @vcRegValue OUTPUT    
           
SET  @intJobRunLogID = @vcRegValue    
    
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
/******************************************************************  
  Parse DataIn
*******************************************************************/  

SET @varLogMsg = 'Parse DataIn'  
  
Insert Into wcDomGBPayment (
	mapDataChangeDate,
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	ClaimNumber,
	TransactionSequenceNumber,
	TransactionDate,
	RecipientNumber,
	RecordType,
	Filler1,
	RecipientInformation,
	ClaimCrossReferenceNumber,
	PolicyNumber,
	PolicyEffDate,
	PolicyEffTime,
	PolicyExpDate,
	PolicyExpTime,
	OptionalInfo,
	Filler2,
	PaymentType,
	PaymentDate,
	PaymentEntryDate,
	PaymentLossAmount1,
	PaymentExpenseAmount,
	ExpenseType,
	DisabilityCode,
	Filler3,
	PaymentSequenceNumber,
	PaymentMessage,
	PayToCode,
	PayeeNameFormat,
	PayeeName,
	PayeeAddressLineOne,
	PayeeAddressLineTwo,
	PayeeAddressLineThree,
	PayeeCity,
	PayeeState,
	PayeeCountry,
	PayeeZipCode,
	PayeeIrsNumber,
	MailToCode,
	MailToNameFormat,
	MailToName,
	MailToAddressLineOne,
	MailToAddressLineTwo,
	MailToAddressLineThree,
	MailToCity,
	MailToState,
	MailToCountry,
	MailToZipCode,
	PaymentControlNumber,
	Filler4,
	CheckNumber,
	CheckStockType,
	CheckHeading1,
	ClientNumber,
	BankNumber,
	AccountNumber,
	BankPlanId,
	Filler5,
	PaymtCodeTable1,
	Filler6,
	ClientOptionalPaymentCodes1,
	ExpenseBreakdownVendorNum1,
	ExpenseBreakdownAmount1,
	ExpenseBreakdownHours1,
	Filler7,
	ClaimAdjustingBranchNumber,
	Filler21,
	ServiceStartDate,
	ServiceEndDate,
	IndemPaymtCode1,
	DciBenefitType1,
	IndemPaymtAmt1,
	Filler22)
Select
	GetDate(),
	@intProdJobId,
	DI.mapJobRunLogID,
	DI.mapDirectionFlag,
	DI.mapSystemID,
	DI.mapClientID,
    'PT',
    Null,
    Null,
    ClaimNumber,
	TransSeqNum,
	Convert (VarChar, Cast (TransactionDt As DateTime),112),
	RecipientNum,
	RecordType,
	Reserved1,
	RecipientInfo,
	CrossRefNum,
	PolicyNumber,
	Convert (VarChar, Cast (PolicyEffDate As DateTime),112),
	PolicyEffTime,
	Convert (VarChar, Cast (PolicyExpDate As DateTime),112),
	PolicyExpTime,
	OptionalInfo,
	Reserved3+Reserved4 + Reserved5 + Reserved6,
	PaymentType,
	Convert (VarChar, Cast (PaymentDate As DateTime),112),
	Convert (VarChar, Cast (PaymntEntryDt As DateTime),112),
	'+' + Right ('000000000000000000' + Replace (Cast (PaymntLossAmt As VarChar),'.',''), 18),
	'+' + Right ('000000000000000000' + Replace (Cast (PayExpenseAmt As VarChar),'.',''), 18),
	ExpenseType,
	DisabilityCd,
	Reserved7,
	PaymentSeqNum,
	PaymentMessage,
	PayToCode,
	PayeeNameForm,
	PayeeOrgName,
	PayeeAddr1,
	PayeeAddr2,
	PayeeAddr3,
	PayeeCity,
	PayeeState,
	PayeeCountry,
	PayeeZip1+PayeeZip2,
	PayeeSsn,
	MailToCode,
	MailtoNameform,
	MailToOrgname,
	MailToAddr1,
	MailToAddr2,
	MailToAddr3,
	MailToCity,
	MailToState,
	MailToCountry,
	MailToZip1+MailToZip2,
	PaymentControl,
	Reserved17+Reserved18+ Reserved20,
	CheckNumber,
	CheckStockTyp,
	CheckHeading,
	Left (BankAccount, 6),
	SubString (BankAccount,7,6),
	Right (BankAccount,9),
	BankPlanId,
	Reserved21,
	PaymtCdTable,
	Reserved23,
	ClntOptPayCd,
	VendorNum,
	'+' + Right ('000000000000000000' + Replace (Cast (ExpenseAmount As VarChar),'.',''), 18),
	'+' + Right ('000000' + Replace (Cast (ExpenseHours As VarChar),'.',''), 6),
	Reserved24,
	AdjustingBrnch,
	Reserved25,
	Convert (VarChar, Cast (ServiceStrtDt As DateTime),112),
	Convert (VarChar, Cast (ServiceEndDt As DateTime),112),
	IndemPaymtCd,
	DciBenType,
	'+' + Right ('000000000000000000' + Replace (Cast (IndemPaymtAmt As VarChar),'.',''), 18),
	ReservedFuture
From dbo.wcDominionHistoryIn DI
Where mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/******************************************************************  
  Archive ESIS Tables  
*******************************************************************/  
   
SET @varLogMsg = 'Archive Dominion Tables'  

EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1557, 'mapClientID,mapRecordId'
EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1558, 'mapClientID,ClaimNumber'
EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1559, 'mapClientID,ClaimNumber'
EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1560, 'mapClientID,mapRecordId'

EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1561, 'mapClientID,mapRecordId'
EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1562, 'mapClientID,ClaimNumber,mapRecordID'  
EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1563, 'mapClientID,ClaimNumber,mapRecordID'  
EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1564, 'mapClientID,mapRecordId'  
EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1565, 'mapClientID,ClaimNumber'  
EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1566, 'mapClientID,ClaimNumber,mapRecordID'  
EXEC sp_BATL_Archive_Table @intClientID, @intProdJobId, 1, 1, 1567, 'mapClientID,,mapRecordId'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END   
  
RETURN  
  
ERRORHANDLER:  
	--Get the SP Name
	SELECT @varStoredProc = OBJECT_NAME(@@PROCID)

		
  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
   ELSE 'General Error at ' + Cast(@intError as varchar)  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN