Create Procedure stage.sp_TCS_JobLogic_Ally_Payroll (
							@intClientID	  	as int,
							@intJobID    		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode  		as int,
							@intAuditMode  		as int,
							@intTrackChanges	as int)
As Begin

/******************************************************************
Purpose :	This Proc will run job-specific logic for the All Financial SI STD Payroll

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges

Returns :   None

Authors	:	Sean Macklin	09-08-2013

History:	Sean Macklin	06-June-2014	QC# 193103
			Added logic to create Control File data.

Notes:

*******************************************************************/
Declare	@intError		int
Declare	@varMessage		varchar(255)
Declare	@varSPName		varchar(50)

Declare @varStoredProc	varchar(200)
Declare @varLogMsg		varchar(500)
Declare @vcRegValue		varchar(255)
Declare @dteRunDate		DateTime

/*
	Declare	@intClientID		int
	Declare	@intJobID			int
	Declare	@intJobRunLogID		int
	Declare	@intTestMode		int
	Declare	@intAuditMode		int
	Declare	@intTrackChanges	int

	Set 	@intClientID		= 22054
	Set		@intJobID 			= 3057
	Set		@intJobRunLogID		= -1
	Set		@intTestMode 		= 1
	Set		@intAuditMode		= 0
	Set		@intTrackChanges	= 0
*/


Set @varStoredProc	= 'sp_TCS_JobLogic_Ally_Payroll'	
/****************************************************************** 
 Get Run Date 
*******************************************************************/ 
Set @varLogMsg = 'Get Run Date' 
 
Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT 
 
If (@vcRegValue Is Null or IsDate (@vcRegValue) = 0) 
Begin
	Set @dteRunDate = GetDate()
End
Else
Begin
	Set @dteRunDate = Convert (DateTime, @vcRegValue) 
End

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/******************************************************************
  Detail Record Mapping
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping'	

Insert Into DataIOGeneric (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5)
Select Distinct
	@intJobID,													-- mapJobID
	@intJobRunLogID,											-- mapJobRunLogID
	0,															-- mapDirectionFlag
	@intSystemID,												-- mapSystemID
	@intClientID,												-- mapClientID
	'DT',														-- mapRecordType
	NULL,														-- mapActionCode
	NULL,														-- mapErrorCode

	ME.SubscriberID,											-- KeyField1
	ME.SubscriberID,											-- KeyField2
	Case
		When IP.EligibilityGroupLabelCode In ('005','006','007','008') Then 'PPL'
		When IP.EligibilityGroupLabelCode = '009' Then 'CGL'
		Else 'STD'
	End,														-- KeyField3
	R8.PayGroupIdentifier,										-- Co Code
	'UN' + Replace (Convert (VarChar,@dteRunDate,1),'/',''),	-- Batch ID
	R8.PayrollEmployeeIdentifier,								-- File #
	Case
		When IP.EligibilityGroupLabelCode In ('005','006','007','008') Then 'PPL'
		When IP.EligibilityGroupLabelCode = '009' Then 'CGL'
		Else 'STD'
	End,														-- Earnings Code
	CP.ClaimPaymentAmount										-- Earnings 3 Amount
From DataIOClaim CL
Inner Join DataIOMember ME
		On CL.SubscriberID = ME.SubscriberID
		And CL.mapJobID = ME.mapJobID
Inner Join dwMapRecord8 R8
	On	R8.mapJobId = ME.mapJobId
	And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
Left Join DataIOIndividualPlan IP
	On IP.mapJobID = CL.mapJobID
	And IP.ClaimID = CL.ClaimID
Left Join DataIOIndividualAgreement IA
	On IA.mapJobID = CL.mapJobID
	And IA.ClaimId = CL.ClaimId
Inner Join (Select
				CP1.SubscriberId,
				Case
					When IP1.EligibilityGroupLabelCode In ('005','006','007','008') Then 'PPL'
					When IP1.EligibilityGroupLabelCode = '009' Then 'CGL'
					Else 'STD'
				End As EarningsCode,
				Sum (IsNull (CP1.ClaimPaymentAmount,0)) As ClaimPaymentAmount
			From DataIOClaimPayment CP1
			Inner Join DataIOClaimPaymentStatus CPS  
				On CP1.mapJobID = CPS.mapJobID  
				And CP1.ClaimID = CPS.ClaimID  
				And CP1.ClaimPaymentID = CPS.ClaimPaymentID  
			Left Join DataIOIndividualPlan IP1
				On IP1.mapJobID = CP1.mapJobID
				And IP1.ClaimID = CP1.ClaimID
			Where	CP1.mapJobID = @intJobID
				And CP1.ClaimPaymentAmount <> 0
			Group By CP1.SubscriberId, 
					Case
						When IP1.EligibilityGroupLabelCode In ('005','006','007','008') Then 'PPL'
						When IP1.EligibilityGroupLabelCode = '009' Then 'CGL'
						Else 'STD'
					End) CP
	On CP.SubscriberID = ME.SubscriberID
	And CP.EarningsCode = 	Case
		When IP.EligibilityGroupLabelCode In ('005','006','007','008') Then 'PPL'
		When IP.EligibilityGroupLabelCode = '009' Then 'CGL'
		Else 'STD'
	End
Where CL.mapJobID = @intJobID
	And IA.PayGroupId = 2

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0   
Begin
	Set @intError = 1  
	Goto ERRORHANDLER  
End

/******************************************************************
  Control File Header Record Mapping
*******************************************************************/
Set @varLogMsg = 'Control File Header Record Mapping'	

Insert Into DataIOGeneric (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7)
Select Distinct
	@intJobID,													-- mapJobID
	@intJobRunLogID,											-- mapJobRunLogID
	0,															-- mapDirectionFlag
	@intSystemID,												-- mapSystemID
	@intClientID,												-- mapClientID
	'HDC',														-- mapRecordType
	NULL,														-- mapActionCode
	NULL,														-- mapErrorCode
	'HDC',
	Replace (Convert (VarChar,@dteRunDate,101),'/',''),
	Replace (Convert (VarChar,@dteRunDate,108),':',''),
	'H1',
	'UE7',
	Replace (Convert (VarChar,@dteRunDate,101),'/',''),
	Replace (Convert (VarChar,@dteRunDate,108),':',''),
	'P',
	'N' ,
	'Y'


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0   
Begin
	Set @intError = 1  
	Goto ERRORHANDLER  
End


/******************************************************************
  Control File Detail Record Mapping
*******************************************************************/
Set @varLogMsg = 'Control File Detail Record Mapping'	

Insert Into DataIOGeneric (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,
	Field21)
Select Distinct
	@intJobID,													-- mapJobID
	@intJobRunLogID,											-- mapJobRunLogID
	0,															-- mapDirectionFlag
	@intSystemID,												-- mapSystemID
	@intClientID,												-- mapClientID
	'DTC',														-- mapRecordType
	NULL,														-- mapActionCode
	NULL,														-- mapErrorCode
	D.Field1,													-- KeyField1
	D.Field1,													-- KeyField2
	D.Field1,													-- KeyField3
	'D',														-- Record ID
	'EPIQBY_UNUM_disability_' + Convert (VarChar(8),@dteRunDate,112) + '_Totals.csv',	-- EPIP File Name
	D.Field1,										-- Company Code
	'UN' + Replace (Convert (VarChar,@dteRunDate,1),'/',''),							-- Batch ID
	'0',														-- Regular hours
	'0',														-- Over Time Hours
	'0',														-- Other hours
	'0',														-- Regular Earnings
	'0',														-- Overtime Earnings
	Sum(Cast (D.Field5 As Money)),									-- Other Earnings
	'0',														-- Federal Tax
	'0',														-- Worked State Tax
	'0',														-- Lived State Tax
	'0',														-- Worked Local Tax
	'0',														-- Lived Local Tax
	'0',														-- Social Security Tax
	'0',														-- Medicare Tax
	'0',														-- SUI/SDI Tax
	'0',														-- Adjust Ded Amount
	'0',														-- Repl Ded Amount
	'0'															-- Memo Amount
From DataIOGeneric D
Where mapJobID = @intJobID
	And mapRecordType = 'DT'
	And mapErrorCode Is Null  
Group By
	D.Field1


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0   
Begin
	Set @intError = 1  
	Goto ERRORHANDLER  
End

/******************************************************************
 Control File Trailer Record Mapping
*******************************************************************/
Set @varLogMsg = ' Control File Trailer Record Mapping'	
Declare @count Int,
		@sumamount Decimal (15,2)
	
Select
	@count = Count (*),
	@sumamount = sum (Cast (Field10 As Decimal (15,2)))
From DataIOGeneric
Where
		mapJobID = @intJobID
	And mapRecordType = 'DTC'

Insert Into DataIOGeneric (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,
	Field21)
Select Distinct
	@intJobID,													-- mapJobID
	@intJobRunLogID,											-- mapJobRunLogID
	0,															-- mapDirectionFlag
	@intSystemID,												-- mapSystemID
	@intClientID,												-- mapClientID
	'TRC',														-- mapRecordType
	NULL,														-- mapActionCode
	NULL,														-- mapErrorCode
	'TRC',														-- KeyField1
	'TRC',														-- KeyField2
	'TRC',														-- KeyField3
	'T',														-- Record ID
	@count,														-- Record Count
	'UE7',														-- Client Database ID
	'0',														-- Filler
	'0',														-- Regular hours
	'0',														-- Over Time Hours
	'0',														-- Other hours
	'0',														-- Regular Earnings
	'0',														-- Overtime Earnings
	@sumamount,													-- Other Earnings	10	Default to: Other Earns
	'0',														-- Federal Tax
	'0',														-- Worked State Tax
	'0',														-- Lived State Tax
	'0',														-- Worked Local Tax
	'0',														-- Lived Local Tax
	'0',														-- Social Security Tax
	'0',														-- Medicare Tax
	'0',														-- SUI/SDI Tax
	'0',														-- Adjust Ded Amount
	'0',														-- Repl Ded Amount
	'0'															-- Memo Amount

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0   
Begin
	Set @intError = 1  
	Goto ERRORHANDLER  
End

/******************************************************************  
Create Message If no records selected
*******************************************************************/  
If (Select count (*) From DataIOGeneric Where mapJobID = @intJobID) = 0
Begin
	Set @varLogMsg = 'Create Record for blank report'
	Insert Into DataIOGeneric (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		KeyField1,
		KeyField2,
		KeyField3,
		Field1)
	Select Distinct
		@intJobID,													-- mapJobID
		@intJobRunLogID,											-- mapJobRunLogID
		0,															-- mapDirectionFlag
		@intSystemID,												-- mapSystemID
		@intClientID,												-- mapClientID
		'DT',														-- mapRecordType
		NULL,														-- mapActionCode
		NULL,														-- mapErrorCode
		'BlankReport',												-- KeyField1
		'BlankReport',												-- KeyField2
		'BlankReport',												-- KeyField3
		'No Records'												-- Co Code

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	
End

If @@ERROR != 0   
Begin
	Set @intError = 1  
	Goto ERRORHANDLER  
End

/******************************************************************  
Create Message If no records selected otherwise update BatchId in JobsRegistry
*******************************************************************/  
If (Select count (*) From DataIOGeneric Where mapJobID = @intJobID And mapRecordType = 'DTC') = 0
Begin
	Set @varLogMsg = 'Create Control File Record for blank report'
	Insert Into DataIOGeneric (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		KeyField1,
		KeyField2,
		KeyField3,
		Field1)
	Select Distinct
		@intJobID,													-- mapJobID
		@intJobRunLogID,											-- mapJobRunLogID
		0,															-- mapDirectionFlag
		@intSystemID,												-- mapSystemID
		@intClientID,												-- mapClientID
		'DT',														-- mapRecordType
		NULL,														-- mapActionCode
		NULL,														-- mapErrorCode
		'BlankReport',												-- KeyField1
		'BlankReport',												-- KeyField2
		'BlankReport',												-- KeyField3
		'No Records'												-- Co Code

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

End

If @@ERROR != 0   
Begin
	Set @intError = 1  
	Goto ERRORHANDLER  
End

Return

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	Select @varMessage = 
		Case @intError
			When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
			Else 'General Error at ' + Cast(@intError as varchar)
		End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	Return

End

go
dba.stagetodbo
go
