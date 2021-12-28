create procedure stage.sp_TCS_JobLogic_Bemis
						(
							@intClientID		as int,
							@intJobID			as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

/******************************************************************
Purpose	:	This Proc will run job-specific logic for Bemis

Inputs	:	ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
		
Returns	:	None

Authors	:	Sean Macklin	09-Nov-2012

History	:	

Notes	:		

*******************************************************************/

Declare	@intError				int
Declare	@varMessage				varchar(255)
Declare	@varSPName				varchar(50)

Declare @varStoredProc			varchar(200)
Declare @varLogMsg				varchar(500)
Declare @vcRegValue				varchar(255)
Declare @RunDate				DateTime
Declare @key					varchar(30)

/*
	Declare	@intClientID		int
	Declare	@intJobID			int
	Declare	@intJobRunLogID		int
	Declare	@intTestMode		int
	Declare	@intAuditMode		int
	Declare	@intTrackChanges	int

	Set 	@intClientID		= 22043
	SET		@intJobID 			= 2678
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


Set @varStoredProc	= 'sp_TCS_JobLogic_Bemis'	

/******************************************************************
  Set Run Date
*******************************************************************/	
Set @varLogMsg = 'Set Run Date'	

Exec sp_mapGetDBRegValue @intClientID, 
						@intJobID, 
						'JobRunDate',
						@vcRegValue OUTPUT
							
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
Begin
	Set @runDate = GetDate()
End
Else
Begin
	Set @runDate = Convert (DateTime, @vcRegValue)
End

Set @vcRegValue = NULL

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @RunDate, 112)

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0
Begin
	Set @intError = 1
	Goto ERRORHANDLER
End

/* TASK0206189 */
select TaxPayerID as	EmployeeTaxpayerID, 
		EmployeeID
into #TmpEmpID
from tcsindividualinfo
where mapJobID = @intJobID


/******************************************************************
  Header Record Mapping
*******************************************************************/
Set @varLogMsg = 'Header Record Mapping'

Select @key = 'H'

Insert Into DataIOGenericFMLA (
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
	Field2)
Select Distinct
	@intJobID,														-- mapJobID
	@intJobRunLogID,												-- mapJobRunLogID
	0,																-- mapDirectionFlag
	@intSystemID,													-- mapSystemID
	@intClientID,													-- mapClientID
	'HD',															-- mapRecordType
	NULL,															-- mapActionCode
	NULL,															-- mapErrorCode
	@key,															-- KeyField1
	@key,															-- KeyField2
	@key,															-- KeyField3
	'H',															-- RecordType
	Convert (Char(10), @runDate, 101)								-- Create Date
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

If @@ERROR != 0
	Begin
		Set @intError = 1
		Goto ERRORHANDLER
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
/******************************************************************
 Create temp table for Protection/Leave Status
*******************************************************************/
Set @varLogMsg = 'Create temp table for Protection/Leave Status'	

Select 
	LPPS.EventID,
	SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
		When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
		When 'APPROVED-NON COUNT' Then '5Approved'
		When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
		When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
		When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
		When 'Cancelled-Error' Then '1Cancelled'
		Else '4Pending'
	End),6,25) As LeaveStatus,
	Cast (SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
		When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
		When 'APPROVED-NON COUNT' Then '5Approved'
		When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
		When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
		When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
		When 'Cancelled-Error' Then '1Cancelled'
		Else '4Pending'
	End),1,4) As Int) As PeriodId,
	Min (Case When L.PeriodTypeCode <> 'INT'  And LPPS.ProtectionStatusDescription Like '%Approved%' Then L.BeginDate Else Null End) As BeginDate
Into #TmpLeaveStatus
From DataIOFMLLeaveProtectionStatus LPPS
Inner Join DataIOFMLLeave L
	On	L.mapJobId = LPPS.mapJobId
	And L.EventID	 = LPPS.EventID
	And L.PeriodID = LPPS.PeriodID
	And L.mapErrorCode Is Null
Left Outer Join DataIOFMLRefLeaveClassification CL
	On	CL.mapJobId = L.mapJobId
	And CL.ClassificationID = L.ClassificationID
Where LPPS.mapJobID = @intJobID
--	And LPPS.ProtectionStatusDescription Like '%Approved%'
	And (CL.STDCoverageIndicatorCode  = 'Y' or L.PeriodTypeCode = 'Full')
Group By
	LPPS.EventID,
	CL.STDCoverageIndicatorCode 
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Record Mapping - 1 FMLA LOA
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping - 1 FMLA LOA'

Insert Into DataIOGenericFMLA (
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
	Field4)
Select Distinct
	@intJobID,																	-- mapJobID
	@intJobRunLogID,															-- mapJobRunLogID
	0,																			-- mapDirectionFlag
	@intSystemID,																-- mapSystemID
	@intClientID,																-- mapClientID
	'DT',																		-- mapRecordType
	NULL,																		-- mapActionCode
	NULL,																		-- mapErrorCode
	L.EventID,																	-- KeyField1
	isnull(isnull(IsNull (dw.EmployeeIdentifier,Emp.EmployeeId),EID.EmployeeID),Ev.mapRecordID),								-- KeyField2
	Case
		When CL.WorkersCompensationIndicatorCode = 'Y' Then 'WKB'
		Else 'LWB'
	End,																		-- KeyField3
	isnull(isnull(IsNull (dw.EmployeeIdentifier,Emp.EmployeeId),EID.EmployeeID),'0'),								-- EmployeeId
	Convert (VarChar(10),Cast (IsNull (TLS.BeginDate,Ev.BeginDate) As  DateTime),101),					-- Effective Date
	'LOA',																		-- Action Code
	Case
		When CL.WorkersCompensationIndicatorCode = 'Y' Then 'WKB'
		Else 'LWB'
	End																			-- Reason Code
From DataIOFMLEvent Ev
Inner Join DataIOFMLEmployee Emp
	On	Ev.mapJobID = Emp.mapJobID
	And Ev.EmployeePartyID = Emp.PartyId
Inner Join DataIOFMLPolicyHolderReportGroup Rg
	On	Rg.mapJobID = Emp.mapJobID
	And Rg.ReportGroupID = Emp.ReportGroupID
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Inner Join DataIOFMLLeave L
	On	L.mapJobId = Ev.mapJobId
	And L.EventID	 = Ev.EventID
	And L.PeriodId = TLS.PeriodId
	And L.mapErrorCode Is Null
Left Outer Join DataIOFMLRefLeaveClassification CL
	On	CL.mapJobId = Ev.mapJobId
	And CL.ClassificationID = L.ClassificationID
Left Outer Join dwMapRecord8 dw
	On	dw.mapJobID = Emp.mapJobID
	And dw.TaxpayerIdentifier = Emp.TaxPayerId
 Left Join #tmpEmpID EID
  on EID.EmployeeTaxPayerID = REPLACE(EMP.TaxPayerID,'-','')
Where	Ev.mapJobID = @intJobID
	And IsNull (dw.SalaryClassIdentifier,'H') = 'H'
	And CL.FMLACoverageIndicatorCode = 'Y'
	And CL.STDCoverageIndicatorCode = 'N' 
	And Exists (Select *
				From DataIOFMLLeave L2 
				Left Outer Join DataIOFMLRefLeaveClassification CL2
					On	CL2.mapJobId = L2.mapJobId
					And CL2.ClassificationID = L2.ClassificationID
				Where	L2.mapJobId = L.mapJobId
					And L2.EventId = L.EventId
					And L2.PeriodTypeCode = 'FULL'
					And L2.CurrentStatus = 'APPROVED')
	And Convert (VarChar(10),Cast (Ev.BeginDate As  DateTime),112) <= Convert (VarChar, @RunDate, 112)
	And TLS.LeaveStatus = 'APPROVED'
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Record Mapping - 2 FMLA RTW
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping - 2 FMLA RTW'

Insert Into DataIOGenericFMLA (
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
	Field4)
Select Distinct
	@intJobID,																	-- mapJobID
	@intJobRunLogID,															-- mapJobRunLogID
	0,																			-- mapDirectionFlag
	@intSystemID,																-- mapSystemID
	@intClientID,																-- mapClientID
	'DT',																		-- mapRecordType
	NULL,																		-- mapActionCode
	NULL,																		-- mapErrorCode
	Ev.EventID,																	-- KeyField1
	isnull(isnull(IsNull (dw.EmployeeIdentifier,Emp.EmployeeId),EID.EmployeeID),Ev.mapRecordID),								-- KeyField2
	'RFL',																		-- KeyField3
	isnull(isnull(IsNull (dw.EmployeeIdentifier,Emp.EmployeeId),EID.EmployeeID),'0'),								-- EmployeeId
	Convert (VarChar(10),Cast (Ev.RTWDate As  DateTime),101),					-- Effective Date
	'RFL',																		-- Action Code
	'RFL'																		-- Reason Code
From DataIOFMLEvent Ev
Inner Join DataIOFMLEmployee Emp
	On	Ev.mapJobID = Emp.mapJobID
	And Ev.EmployeePartyID = Emp.PartyId
Inner Join DataIOFMLPolicyHolderReportGroup Rg
	On	Rg.mapJobID = Emp.mapJobID
	And Rg.ReportGroupID = Emp.ReportGroupID
Left Outer Join dwMapRecord8 dw
	On	dw.mapJobID = Emp.mapJobID
	And dw.TaxpayerIdentifier = Emp.TaxPayerId
 Left Join #tmpEmpID EID
  on EID.EmployeeTaxPayerID = REPLACE(EMP.TaxPayerID,'-','')
Where	Ev.mapJobID = @intJobID
	And IsNull (dw.SalaryClassIdentifier,'H') = 'H'
	And	Ev.RTWDateTypeCode = 'C'
	And Ev.RTWDate Is Not Null
	And Exists (Select *
				From DataIOFMLLeave L2 
				Left Outer Join DataIOFMLRefLeaveClassification CL2
					On	CL2.mapJobId = L2.mapJobId
					And CL2.ClassificationID = L2.ClassificationID
				Where	L2.mapJobId = Ev.mapJobId
					And L2.EventId = Ev.EventId
					And L2.PeriodTypeCode = 'FULL'
					And L2.CurrentStatus = 'APPROVED'
					And	CL2.FMLACoverageIndicatorCode = 'Y')
	And Convert (VarChar(10),Cast (Ev.RTWDate As  DateTime),112) <= Convert (VarChar, @RunDate, 112)

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Record Mapping - 3 STD Elimination
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping - 3 STD Elimination'

Insert Into DataIOGenericFMLA (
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
	Field4)
Select Distinct
	@intJobID,																	-- mapJobID
	@intJobRunLogID,															-- mapJobRunLogID
	0,																			-- mapDirectionFlag
	@intSystemID,																-- mapSystemID
	@intClientID,																-- mapClientID
	'DT',																		-- mapRecordType
	NULL,																		-- mapActionCode
	NULL,																		-- mapErrorCode
	C.ClaimId,																	-- KeyField1
	isnull(isnull(IsNull (dw.EmployeeIdentifier,Emp.EmployeeId),EID.EmployeeID),C.mapRecordID),								-- KeyField2
	'STD',																		-- KeyField3
	isnull(isnull(IsNull (dw.EmployeeIdentifier,Emp.EmployeeId),EID.EmployeeID),'0'),								-- EmployeeId
	Convert (VarChar(10),IsNull (DateAdd (Day,STD.UserEliminationDayQuantity * -1 + 1,STD.UserEliminationPeriodEndDate),DateAdd (Day,STD.PlanEliminationQuantity * -1 + 1, STD.PlanEliminationPeriodEndDate)),101),	-- Effective Date
	'STD',																		-- Action Code
	'STD'																		-- Reason Code
From DataIOClaim C
Inner Join DataIOIndividualPlan IP
	On IP.ClaimID = C.ClaimID
	And IP.mapJobID = C.mapJobID
Inner Join DataIOSTDClaimCoverage STD
	On STD.ClaimID = C.ClaimID
	And STD.mapJobID = C.mapJobID
Inner Join DataIOClaimantInfo CI
	On	CI.ClaimId = C.ClaimId
	And	CI.mapJobId = C.mapJobID
Inner Join DataIOClaimStatus CS
	On	CS.ClaimId = C.ClaimId
	And	CS.mapJobId = C.mapJobID
Inner Join DataIOMember ME
	On	CI.MemberId = ME.MemberId
	And	ME.mapJobID = C.mapJobID
Left Outer Join dwMapRecord8 dw
	On	dw.mapJobID = C.mapJobID
	And dw.TaxpayerIdentifier = Replace (ME.SSN,'-','')
Left Outer Join DataIOFMLEmployee Emp
	On	Emp.mapJobID = C.mapJobID
	And Emp.TaxPayerID = Replace (ME.SSN,'-','') 
 Left Join #tmpEmpID EID
  on EID.EmployeeTaxPayerID = REPLACE(EMP.TaxPayerID,'-','')
Where C.mapJobID = @intJobID
	And IsNull (dw.SalaryClassIdentifier,'H') = 'H'
	And Not (    CS.ClaimStatusEventCode = 'CL'
			 And IsNull (CI.FullTimeRTWDate, CI.PartTimeRTWDate) Is NULL)
	And	(   (ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode Not In ('DENIAL', 'MUERR'))
		 or  (ClaimStatusEventCode = 'OP' And ClaimStatusTypeCode In ( 'PAYINP')))
	And IP.EligibilityGroupLabelCode In ('005','006','007','008')
	And (   STD.PlanEliminationPeriodEndDate Is Not Null
		 Or STD.UserEliminationPeriodEndDate Is Not Null)
	And CI.DisabilityCertifyEndDate >= IsNull (DateAdd (Day,STD.UserEliminationDayQuantity * -1 + 1,STD.UserEliminationPeriodEndDate),DateAdd (Day,STD.PlanEliminationQuantity * -1 + 1, STD.PlanEliminationPeriodEndDate))
	And Convert (VarChar(10),IsNull (DateAdd (Day,STD.UserEliminationDayQuantity * -1 + 1,STD.UserEliminationPeriodEndDate),DateAdd (Day,STD.PlanEliminationQuantity * -1 + 1, STD.PlanEliminationPeriodEndDate)),112)<= Convert (VarChar, @RunDate, 112)

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Record Mapping - Error Out Records with STD and RFL on same date
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping - Error Out Records with STD and RFL on same date'

Update D1
	Set mapErrorCode = '99'
From DataIOGenericFMLA D1
Inner Join DataIOGenericFMLA D2
	On	D2.mapJobId = D1.mapJobId
	And D2.KeyField1 = D1.KeyField1
	And D2.KeyField2 = D1.KeyField2
	And D2.KeyField3 =	Case D1.KeyField3
							When 'RFL' then 'STD'
							When 'STD' Then 'RFL'
						End
	And D2.mapJobRunLogID = D1.mapJobRunLogID
	And D2.Field2 = D1.Field2 
Where D1.mapJobId = @intJobID
	And D1.mapActionCode Is Not Null 
	And D1.KeyField3 In ('RFL','STD')

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

Return

ErrorHandler:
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
	
	
	RaisError(@varMessage, 16, 1)

	Return

End

go
dba.stagetodbo
go
