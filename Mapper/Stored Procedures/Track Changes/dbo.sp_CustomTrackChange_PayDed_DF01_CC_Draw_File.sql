Create Procedure stage.sp_CustomTrackChange_PayDed_DF01_CC_Draw_File (    
	@intClientID		as int,     
	@intJobID			as int,   
	@intLogLoadID		as int,    
	@intTestMode		as int,    
	@intAuditMode		as int,    
	@intTrackChanges	as int)    

As Begin

/******************************************************************
Purpose : This proc will map extracted data for PayDed CC Files

Inputs	:	ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges

Returns	:	None

Authors	:	Sean Macklin	03-Sep-2012

History	:

Notes	:

*******************************************************************/

Declare	@intError		int
Declare	@varMessage		varchar(255)
Declare	@varSPName		varchar(50)
Declare @varStoredProc	varchar(200)
Declare @varLogMsg		varchar(200)

Set Nocount On
  
Set @varStoredProc = 'sp_CustomTrackChange_PayDed_DF01_CC_Draw_File'

-- Update PayrollRecordType to reflect mapActionCode
Set @varLogMsg = 'Update PayrollRecordType to Reflect mapActionCode'

Update DataIOPayDedDetailCC
	Set	PayrollRecordType = mapActionCode
Where	mapJobID   = @intJobID

If @@ERROR != 0   
	Begin
		Set  @intError = 10
		Goto ERRORHANDLER
	End

Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  

-- Update EmployeeDrawAmount to zero draw amount for terms
Set @varLogMsg = 'Update EmployeeDrawAmount (Zero for Terms)'

Update DataIOPayDedDetailCC
	Set	PayrollEmployeeDrawAmount = 0
Where	mapJobID = @intJobID
	And PayrollRecordType   = 'T'  
  
If @@ERROR != 0
	Begin
		Set  @intError = 10
		Goto  ERRORHANDLER
	End

Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

-- Update EmployeeDrawAmount to zero pad
Set @varLogMsg = 'Update EmployeeDrawAmount (Zero Pad)'

Update DataIOPayDedDetailCC
	Set	PayrollEmployeeDrawAmount = RIGHT(REPLICATE('0', 11) + Cast(PayrollEmployeeDrawAmount AS varchar), 11)
Where mapJobID = @intJobID

If @@ERROR != 0
	Begin
		Set  @intError = 10
		Goto  ERRORHANDLER
	End

Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

--*** Final Header Processing ***--
Set @varLogMsg = 'Update Draw Amount & Record Count in DataIO header table.'

Declare @intDrawAmtHdr  AS Int
Declare @intHdrRecordCnt AS Int

Select @intDrawAmtHdr  = Sum (Cast(PayrollEmployeeDrawAmount AS Int))
From DataIOPayDedDetailCC
Where mapJobID   = @intJobID

Select @intHdrRecordCnt = Count(*)
From DataIOPayDedDetailCC
Where mapJobID = @intJobID

Update DataIOPayDedHeader
Set	PayrollEmployeeDrawAmtHdr = RIGHT(REPLICATE('0', 13) + Cast(@intDrawAmtHdr AS varchar), 13),
	PayrollInsuredCnt   = RIGHT(REPLICATE('0', 9) + Cast(@intHdrRecordCnt AS varchar), 9),
	PayrollHdrRecordCnt   = RIGHT(REPLICATE('0', 9) + Cast(@intHdrRecordCnt AS varchar), 9)
Where mapJobID = @intJobID

If @@ERROR != 0
	Begin
		Set @intError = 1
		Goto ERRORHANDLER
	End

Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

Set @varLogMsg = 'Update date formats in DataIO header table.'

Exec sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollCycleDate', 994, 0
Exec sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollBillFromDate', 994, 0
Exec sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollBillToDate', 994, 0

If @@ERROR != 0
	Begin  
		Set @intError = 1  
		Goto ERRORHANDLER  
	End  

Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

Return

ERRORHANDLER:  
 --Get the SP Name from the SysObjects Table  
 Select @varSPName = Name  
 From SysObjects  
 Where ID = @@PROCID  
  
 -- Store the Error Message in the var  
 Select @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
   End  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 Return
 
End
Go
 
Exec dba.StageToDbo
Go