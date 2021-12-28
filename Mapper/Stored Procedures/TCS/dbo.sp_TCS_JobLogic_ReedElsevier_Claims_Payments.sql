Create Procedure stage.sp_TCS_JobLogic_ReedElsevier_Claims_Payments (
	@intClientID As int,
	@intJobID As int,
	@intSystemID As int,
	@intJobRunLogID As int,
	@intTestMode As int,
	@intAuditMode As int,
	@intTrackChanges As int) 

As Begin
 
/****************************************************************** 
Purpose : This Proc will run logic fOr Reed Elsevier claims & payments 
 files 
 
Inputs : ClientID 
 JobID 
 TestMode 
 AuditMode 
 TrackChanges 
 
Returns : None 
 
Authors : Sean Macklin	09-Aug-2011
 
History: 

 
Notes: 
 
 
*******************************************************************/ 
 
Declare @intError int 
Declare @varMessage VarChar(255) 
Declare @varSPName VarChar(50) 
 
Declare @varStoredProc VarChar(200) 
Declare @varLogMsg VarChar(500) 
Declare @vcRegValue VarChar(255) 
Declare @intPayFrequency int 
Declare @dtPayStart datetime 
Declare @dtPayEnd datetime 
Declare @runDate datetime 

/* 
Declare @intClientID int 
Declare @intJobID int 
Declare @intJobRunLogID int 
Declare @intTestMode int 
Declare @intAuditMode int 
Declare @intTrackChanges int 
Declare @intSystemID int 
 
Set @intClientID = 220233
Set @intJobID = 1601
Set @intJobRunLogID = -1 
Set @intTestMode = 1 
Set @intAuditMode = 0 
Set @intTrackChanges = 0 
Set @intSystemID = 3 
 
Exec sp_TCS_JobLogic_ReedElsevier_Claims_Payments
 @intClientID, 
 @intJobID, 
 @intSystemID, 
 @intJobRunLogID, 
 @intTestMode, 
 @intAuditMode, 
 @intTrackChanges 
*/ 
 
 
Set @varStoredProc = 'sp_TCS_JobLogic_ReedElsevier_Claims_Payments' 
 
/****************************************************************** 
 Set Run Date 
*******************************************************************/ 
Set @varLogMsg = 'Set Run Date' 
 
Exec sp_mapGetDBRegValue @intClientID, 
	@intJobID, 
	'JobRunDate', 
	@vcRegValue Output 
 
If (@vcRegValue Is Null Or IsDate(@vcRegValue) = 0)
Begin 
	Set @runDate = GetDate() 
End 
Else 
Begin 
	Set @runDate = Convert(datetime, @vcRegValue) 
End 
 
Set @vcRegValue = NULL 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Get CPPaymentsFrequency Registry Value 
*******************************************************************/ 
 
Set @varLogMsg = 'Get CPPaymentsFrequency Registry Value' 
 
Exec sp_mapGetDBRegValue @intClientID, 
	@intJobID, 
	'CPPaymentsFrequency', 
	@vcRegValue Output 
 
If (IsNumeric(@vcRegValue) = 1) 
Begin 
	Set @intPayFrequency = Convert(int, @vcRegValue) 

	If (@intPayFrequency = 5) --Monthly 
	Begin 
		Set @dtPayStart = DATEADD(MONTH, DATEDIfF(MONTH, 0, @runDate) - 1,0) 
		Set @dtPayEnd = DATEADD(MONTH, DATEDIfF(MONTH, 0, @runDate),0) 
		Set @dtPayEnd = DATEADD(ms, -2, @dtPayEnd) 
	End 
	Else If (@intPayFrequency = 7) --Quarterly 
	Begin 
		Set @dtPayStart = DATEADD(QUARTER, DATEDIfF(QUARTER, 0, @runDate) - 1,0) 
		Set @dtPayEnd = DATEADD(QUARTER, DATEDIfF(QUARTER, 0, @runDate),0) 
		Set @dtPayEnd = DATEADD(ms, -2, @dtPayEnd) 
	End 
	Else If (@intPayFrequency = 10) --Semi Annual 
	Begin 
		Set @dtPayStart = DATEADD(MONTH, DATEDIfF(MONTH, 0, @runDate) - 6,0) 
		Set @dtPayEnd = DATEADD(MONTH, DATEDIfF(MONTH, 0, @runDate),0) 
		Set @dtPayEnd = DATEADD(ms, -2, @dtPayEnd) 
	End 
	Else 
	Begin 
		Set @varLogMsg = 'Error - Expecting 5,7, Or 10 As the value fOr the CPPaymentsFrequency Job Registry Key' 
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
		RaisError(@varLogMsg, 16, 1) 
		Return 
	End 
End 
Else 
Begin 
	Set @varLogMsg = 'Error - Expecting numeric value fOr the CPPaymentsFrequency Job Registry Key' 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
	RaisError(@varLogMsg, 16, 1) 
	Return 
End 
 
Select @dtPayStart = '2003-01-01'

Set @vcRegValue = NULL 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 1' 
 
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
	Field21,
	Field22,
	Field23,
	Field24,
	Field25,
	Field26,
	Field27,
	Field28,
	Field29,
	Field30,
	Field31,
	Field32,
	Field33)
Select Distinct
	@intJobID,																		-- mapJobID 
	@intJobRunLogID,																-- mapJobRunLogID 
	0,																				-- mapDirectionFlag 
	@intSystemID,																	-- mapSystemID 
	@intClientID,																	-- mapClientID 
	'CLM',																			-- mapRecordType 
	NULL,																			-- mapActionCode 
	NULL,																			-- mapErrorCode 
	C.SubscriberID,																	-- KeyField1 
	C.ClaimID,																		-- KeyField2 
	IA.DivisionID,																	-- KeyField3 
	Case																			-- Claimant Name
		When Len(RTrim(ME.NameMiddle)) > 0 Then RTrim(ME.NameFirst) + ' ' + RTrim(ME.NameMiddle) + ' ' + RTrim(ME.NameLast)
		Else RTrim(ME.NameFirst) + ' ' + RTrim(ME.NameLast)
	End,
	Replace(ME.SSN,'-',''),															-- SSN
	IA.PolicyID,																	-- Policy Number 
	IA.DivisionID,																	-- Division 
	Left(ME.Zip, 5),																-- Zip 
--	Right ('000000000' + RTrim (C.ClaimId),9),										-- Claim Number 
	Case																			-- Claim Number 
		When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1) 
		Else Replace(STR(C.SourceSystemClaimID, 9), ' ','0') 
	End,
	Case																			-- Type of Benefit 
		When C.AdminAreaCode = 'SIL' Then 'SILTD' 
		When C.AdminAreaCode = 'SIS' Then 'SISTD' 
		Else C.AdminAreaCode 
	End,
	NULL,																			-- Claim Value 
	ME.GEnderCode,																	-- Gender 
	Convert(VarChar(10), ME.BirthDate, 101),										-- Date of Birth 
	Convert(VarChar(10), CI.EmployeeHireDate, 101),									-- Date of Hire 
	NULL,																			-- Customer Care Specialist 
	Convert(VarChar(10), CLI.DisabilityBeginDate, 101),								-- Disability Date 
	Convert(VarChar(10), CLI.LastWorkDate, 101),									-- Date Last Worked 
	Convert(VarChar(10), C.ClaimReceiveDate, 101),									-- Claim Received Date 
	NULL,																			-- Last Payment Date 
	M.OCICurrentStatus,																-- Current Status 
	NULL,																			-- Current Status Date 
	M.OCIStatusReasOn,																-- Status ReasOn 
	NULL,																			-- Division - Name 
	Case																			-- ICD9 Code 
		When C.AdminAreaCode In ('SIL','SIS') Then CLI.PrimaryDiagnosisCode
		Else ''
	End,
	NULL,																			-- Commence Date 
	Convert(VarChar(10), CLI.DisabilityCertIfyEndDate, 101),						-- Approved-thru Date 
	Convert(VarChar(10), CLI.ClaimResolutionExpectedDate, 101),						-- Estimated Return to Work Date 
	CLI.OccupationRelatedCode,														-- Work Related 
	CLI.WorkLevelCode,																-- Work Type 
	Convert(VarChar(10), CLI.FullTimeRTWDate, 101),									-- Date Returned to work full duty 
	Convert(VarChar(10), CLI.PartTimeRTWDate, 101),									-- Date Returned to work modIfied duty 
	ME.State,																		-- State of Residence 
	NULL,																			-- Total Offsets 
	NULL,																			-- SS Offsets 
	'UNM',																			-- Source 
	NULL																			-- Total Amount Paid 
From DataIOClaim C 
Inner Join DataIOIndividualAgreement IA 
	On	C.SubscriberID = IA.SubscriberID 
	And C.ClaimID = IA.ClaimID 
	And C.mapJobID = IA.mapJobID 
Inner Join DataIOMember ME 
	On	C.SubscriberID = ME.SubscriberID 
	And C.mapJobID = ME.mapJobID 
Inner Join DataIOInsuredClaimInfo CI 
	On	C.SubscriberID = CI.SubscriberID 
	And C.ClaimID = CI.ClaimID 
	And C.mapJobID = CI.mapJobID
Inner Join DataIOClaimantInfo CLI 
	On	C.SubscriberID = CLI.SubscriberID 
	And C.ClaimID = CLI.ClaimID 
	And C.mapJobID = CLI.mapJobID 
Inner Join DataIOClaimStatus CS 
	On	C.SubscriberID = CS.SubscriberID 
	And C.ClaimID = CS.ClaimID 
	And C.mapJobID = CS.mapJobID 
Inner Join carOCIBASClaimStatusMapping M 
	On	M.BASEventCode = CS.ClaimStatusEventCode 
	And M.BASTypeCode = CS.ClaimStatusTypeCode 
	And M.BASReasonCode = CS.ClaimStatusReasonCode 
Where C.mapJobID = @intJobID 
and 
(Select MAX(CP2.ClaimPaymentRecordCreateTimestamp)
			From DataIOClaimPayment CP2
			Where mapJobID = @intJobID
--  And CP2.PayeeCustomerID	= CP2.SubscriberID
			and cp2.ClaimId = C.ClaimId) >= '2003-01-01'
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 2 - Total Offsets 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 2 - Total Offsets' 
 
Select	CPD.ClaimID,
		Sum(CPD.ComponentAmount) As Total
Into #TmpData1 
From DataIOGeneric D 
Inner Join DataIOClaimPaymentDetail CPD 
	On	D.KeyField1 = CPD.SubscriberID 
	And D.KeyField2 = CPD.ClaimID 
	And D.mapJobID = CPD.mapJobID 
Inner Join basComponentRefTable CRef 
	On	CPD.ComponentCode = CRef.ComponentCode 
	And D.mapJobID = CRef.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
	And CRef.ComponentCategoryCode = 'OFF' 
	And CPD.ComponentCode Not In ('ERPSS','ERFSS','PSS','FSS','SSR') 
Group By CPD.ClaimID 
 
Update D 
	Set Field30 = Convert(VarChar, ISNULL(t.Total, 0)) 
From DataIOGeneric D 
Inner Join #TmpData1 t 
	On D.KeyField2 = t.ClaimID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
 
Drop Table #TmpData1 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 3 - SS Offsets 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 3 - SS Offsets' 
 
Select	CPD.ClaimID,
		Sum(CPD.ComponentAmount) As Total
Into #TmpData2 
From DataIOGeneric D 
Inner Join DataIOClaimPaymentDetail CPD 
	On	D.KeyField1 = CPD.SubscriberID 
	And D.KeyField2 = CPD.ClaimID 
	And D.mapJobID = CPD.mapJobID 
--Inner Join basComponentRefTable CRef 
--	On	CPD.ComponentCode = CRef.ComponentCode 
--	And D.mapJobID = CRef.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
	And CPD.ComponentCode In ('ERPSS','ERFSS','PSS','FSS','SSR') 
Group By CPD.ClaimID 
 
Update D 
	Set Field31 = Convert(VarChar, ISNULL(t.Total,0)) 
From DataIOGeneric D 
Inner Join #TmpData2 t 
	On D.KeyField2 = t.ClaimID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
 
Drop Table #TmpData2 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 4 - Claim Value 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 4A - Claim Value - Create temp Table to get latest ClaimPaymentStatusCode' 
 
--Create temp Table to get latest ClaimPaymentStatusCode 
Select	ClaimID,
		ClaimPaymentID,
		MAX(PaymentStatusRecordCreateTimestamp) As MaxDate,
		CAST (NULL As nchar(8)) As ClaimPaymentStatusCode
Into #TmpClms 
From DataIOClaimPaymentStatus 
Where mapJobID = @intJobID 
Group By ClaimID, ClaimPaymentID 
 
Create Index Idx_TmpClms On #TmpClms (ClaimId, ClaimPaymentId) 
 
Update #TmpClms 
	Set ClaimPaymentStatusCode = CPS.ClaimPaymentStatusCode 
From DataIOClaimPaymentStatus CPS 
Inner Join #TmpClms t 
	On	CPS.ClaimID = t.ClaimID 
	And CPS.ClaimPaymentID = t.ClaimPaymentID 
	And CPS.PaymentStatusRecordCreateTimestamp = t.MaxDate 
Where CPS.mapJobID = @intJobID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4B - Get a total of COM payments ' 
 
--Get a total of COM payments 
Select	CPD.ClaimID,
		CPD.ClaimPaymentID,
		Sum(ISNULL(CPD.ComponentAmount, 0)) As Total
Into #TmpClmPyms 
From DataIOGeneric D 
Inner Join DataIOClaimPaymentDetail CPD 
	On	D.KeyField1 = CPD.SubscriberID 
	And D.KeyField2 = CPD.ClaimID 
	And D.mapJobID = CPD.mapJobID 
Inner Join #TmpClms t 
	On	CPD.ClaimID = t.ClaimID 
	And CPD.ClaimPaymentID = t.ClaimPaymentID 
Inner Join basComponentRefTable CRef 
	On	CPD.ComponentCode = CRef.ComponentCode 
	And D.mapJobID = CRef.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
	And CRef.ComponentCategoryCode In ('BEN','ADD') 
	And t.ClaimPaymentStatusCode In ('SCOM','FCOM') 
Group By CPD.ClaimID, CPD.ClaimPaymentID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4C - subtract OVPRs ' 
 
--subtract OVPRs that correspond to the SCOM/FCOMs above (OVPRs are subtracted later, so this prevents doing it twice) 
Select	CPD.ClaimID,
		CPD.ClaimPaymentID,
		Sum(ABS(ISNULL(CPD.ComponentAmount, 0))) As Total
Into #tmpOVPR 
From #TmpClmPyms p 
Inner Join DataIOClaimPaymentDetail CPD 
	On	p.ClaimID = CPD.ClaimID 
	And p.ClaimPaymentID = CPD.ClaimPaymentID 
Where	CPD.mapJobID = @intJobID 
	And CPD.ComponentCode In ('OVPR') 
Group By CPD.ClaimID,
		CPD.ClaimPaymentID 
 
Select	p.ClaimID,
		Sum(p.Total) - Sum(ISNULL(OVPR.Total, 0)) As Total
Into #TmpClmPyms2 
From #TmpClmPyms p 
Left Join #tmpOVPR OVPR 
	On	p.ClaimID = OVPR.ClaimID 
	And p.ClaimPaymentID = OVPR.ClaimPaymentID 
Group By p.ClaimID 
 
Drop Table #TmpClmPyms 
Drop Table #tmpOVPR 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4D - get gross benefit' 
 
--get gross benefit 
Select	CPD.ClaimID,
		Sum(ISNULL(CPD.ComponentAmount, 0)) As Total
Into #TmpData3 
From DataIOGeneric D 
Inner Join DataIOClaimPaymentDetail CPD 
	On	D.KeyField1 = CPD.SubscriberID 
	And D.KeyField2 = CPD.ClaimID 
	And D.mapJobID = CPD.mapJobID 
Inner Join #TmpClms t 
	On	CPD.ClaimID = t.ClaimID 
	And CPD.ClaimPaymentID = t.ClaimPaymentID 
Inner Join basComponentRefTable CRef 
	On	CPD.ComponentCode = CRef.ComponentCode 
	And D.mapJobID = CRef.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
	And CRef.ComponentCategoryCode In ('BEN','ADD') 
	And t.ClaimPaymentStatusCode Not In ('RCOM') 
Group By CPD.ClaimID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4E - get offsets' 
 
--get offsets 
Select	CPD.ClaimID,
		Sum(ISNULL(CPD.ComponentAmount, 0)) As Total
Into #TmpData4 
From DataIOGeneric D 
Inner Join DataIOClaimPaymentDetail CPD 
	On	D.KeyField1 = CPD.SubscriberID 
	And D.KeyField2 = CPD.ClaimID 
	And D.mapJobID = CPD.mapJobID 
Inner Join #TmpClms t 
	On	CPD.ClaimID = t.ClaimID 
	And CPD.ClaimPaymentID = t.ClaimPaymentID 
Inner Join basComponentRefTable CRef 
	On	CPD.ComponentCode = CRef.ComponentCode 
	And D.mapJobID = CRef.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
	And (CRef.ComponentCategoryCode = 'OFF' Or CRef.ComponentCode = 'OVPR') 
	And t.ClaimPaymentStatusCode Not In ('RCOM') 
Group By CPD.ClaimID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4F - compute Claim Value' 
 
--compute Claim Value 
Update D 
	Set D.Field8 = Convert(VarChar, ISNULL(t3.Total, 0) + ISNULL(t4.Total, 0) - ISNULL(p.Total, 0)) 
From DataIOGeneric D 
Left Join #TmpData3 t3 
	On D.KeyField2 = t3.ClaimID 
Left Join #TmpData4 t4 
	On D.KeyField2 = t4.ClaimID 
Left Join #TmpClmPyms2 p 
	On D.KeyField2 = p.ClaimID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
 
Drop Table #TmpData3 
Drop Table #TmpData4 
Drop Table #TmpClmPyms2 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 5 - Last Payment Date 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 5 - Last Payment Date' 
 
Update D 
	Set Field16 = Convert(VarChar(10), mCP.maxTime, 101) 
From DataIOGeneric D 
Inner Join (Select ClaimID, MAX(ClaimPaymentRecordCreateTimestamp) As maxTime 
			From DataIOClaimPayment 
			Where mapJobID = @intJobID 
			Group By ClaimID) As mCP 
	On mCP.ClaimID = D.KeyField2 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 6 - Customer Care Specialist 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 6 - Customer Care Specialist' 
 
Update D 
	Set Field12 = RTrim(ME.NameLast) + ', ' + RTrim(ME.NameFirst) 
From DataIOGeneric D 
Inner Join DataIOClaim C 
	On	D.KeyField2 = C.ClaimID 
	And D.mapJobID = C.mapJobID 
Inner Join DataIOMember ME 
	On	C.UserID = ME.LoginUserName 
	And D.mapJobID = ME.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
	And ME.LoginUserName IS Not NULL 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 7 - Division Name 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 7 - Division Name' 
 
Update D 
	Set Field20 = RTrim(PD.FirstDivisionName) + ' ' + RTrim(PD.SecondDivisionName) 
From DataIOGeneric D 
Inner Join DataIOPolicyDivision PD 
	On	D.Field3 = PD.PolicyID 
	And D.Field4 = PD.DivisionID 
	And D.mapJobID = PD.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 8 - Commence Date 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 8 - Commence Date' 
 
Update D 
	Set Field22 = Convert(VarChar(10), DateAdd (day, 1, IsNull (STD.UserEliminationPeriodEndDate, STD.PlanEliminationPeriodEndDate)),101)
From DataIOGeneric D 
Inner Join DataIOSTDClaimCoverage STD 
	On	D.KeyField2 = STD.ClaimID 
	And D.mapJobID = STD.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
	And D.Field22 Is Null 
 
Update D 
Set Field22 = Convert(VarChar(10), DateAdd (day, 1, IsNull (LTD.UserEliminationPeriodEndDate, LTD.PlanEliminationPeriodEndDate)), 101)
From DataIOGeneric D 
Inner Join DataIOLTDClaimCoverage LTD 
	On	D.KeyField2 = LTD.ClaimID 
	And D.mapJobID = LTD.mapJobID 
Where D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
	And D.Field22 Is Null 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 9 - Total Amount Paid 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 9 - Total Amount Paid' 
 
--Get an initial total 
Select	CP.ClaimID,
		Sum(ISNULL(CP.ClaimPaymentAmount, 0)) As Total
Into #TmpData5 
From DataIOClaimPayment CP 
Inner Join #TmpClms CPS 
	On	CP.ClaimID = CPS.ClaimID 
	And CP.ClaimPaymentID = CPS.ClaimPaymentID 
Where	CP.mapJobID = @intJobID 
	And IsNumeric(CP.ClaimPaymentAmount) = 1 
	And CPS.ClaimPaymentStatusCode Not In ('RCOM','FCOM') 
Group By CP.ClaimID 
 
--Get total to subtract From initial total 
Select	CP.ClaimID,
		Sum(ABS(ISNULL(CP.ClaimPaymentAmount, 0))) As Total
Into #TmpDataComs 
From DataIOClaimPayment CP 
Inner Join #TmpClms CPS 
	On	CP.ClaimID = CPS.ClaimID 
	And CP.ClaimPaymentID = CPS.ClaimPaymentID 
Where	CP.mapJobID = @intJobID 
	And IsNumeric(CP.ClaimPaymentAmount) = 1 
	And CPS.ClaimPaymentStatusCode In ('SCOM','FCOM')
Group By CP.ClaimID 
 
--Subtract payments 
Update t5 
	Set Total = ISNULL(t5.Total, 0) - ISNULL(CP.Total, 0) 
From #TmpData5 t5 
Inner Join #TmpDataComs CP 
	On t5.ClaimID = CP.ClaimID 
 
--Map Total Amount Paid to DataIOGeneric 
Update D 
	Set Field33 = Convert(VarChar, ISNULL(t5.Total, 0)) 
From DataIOGeneric D 
Inner Join #TmpData5 t5 
	On D.KeyField2 = t5.ClaimID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
 
Drop Table #TmpData5 
Drop Table #TmpDataComs 
Drop Table #TmpClms 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 10 - Current Status Date 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 10 - Current Status Date' 
 
Update D 
	Set Field18 = Convert(VarChar(10), C.ClaimStatusEffectiveDate, 101) 
From DataIOGeneric D 
Inner Join DataIOClaimStatus C 
	On	D.KeyField2 = C.ClaimID 
	And D.mapJobID = C.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.Field18 Is Null 
	And D.mapRecordType = 'CLM' 
	And D.Field17 In ('Closed') 
 
Update D 
	Set Field18 = Convert(VarChar(10), DateAdd(day, 1, IsNull (LTD.UserEliminationPeriodEndDate,LTD.PlanEliminationPeriodEndDate)), 101)
From DataIOGeneric D 
Inner Join DataIOLTDClaimCoverage LTD 
	On	D.KeyField2 = LTD.ClaimID 
	And D.mapJobID = LTD.mapJobID 
Where D.mapJobID = @intJobID 
	And D.Field18 Is Null 
	And D.mapRecordType = 'CLM' 
	And D.Field17 In ('Open') 
 
Update D 
	Set Field18 = Convert(VarChar(10), DateAdd (day, 1, IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 101)
From DataIOGeneric D 
Inner Join DataIOSTDClaimCoverage STD 
	On	D.KeyField2 = STD.ClaimID 
	And D.mapJobID = STD.mapJobID 
Where D.mapJobID = @intJobID 
	And D.Field18 Is Null 
	And D.mapRecordType = 'CLM' 
	And D.Field17 In ('Open') 

--3/31 
Update D 
	Set Field18 = Convert(VarChar(10), C.RowCreateDate, 101) 
From DataIOGeneric D 
Inner Join DataIOClaimStatus C 
	On	D.KeyField2 = C.ClaimID 
	And D.mapJobID = C.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.Field18 Is Null 
	And D.mapRecordType = 'CLM' 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Trailer Mapping 
*******************************************************************/ 

Set @varLogMsg = 'Claim Trailer Mapping' 

Declare @ClaimRecords int 
Declare @TotalAmount Decimal(12,2) 

Select @ClaimRecords = COUNT(*) 
From DataIOGeneric 
Where	mapJobID = @intJobID 
	And mapRecordType = 'CLM' 

Select	@TotalAmount = IsNull (Sum(Convert(Decimal(10,2), Field33)), 0) 
From DataIOGeneric 
Where	mapJobID = @intJobID 
	And mapRecordType = 'CLM' 
	And Field33 IS Not NULL 

Declare @key VarChar(30) 

Select @key = Convert(VarChar, getdate(), 121) 
Select @key = Replace(@key, '-','') 
Select @key = Replace(@key, ' ','') 
Select @key = Replace(@key, ':','') 
Select @key = Replace(@key, '.','') 
 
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
	Field3) 
Select
	@intJobID,								-- mapJobID 
	@intJobRunLogID,						-- mapJobRunLogID 
	0,										-- mapDirectionFlag 
	@intSystemID,							-- mapSystemID 
	@intClientID,							-- mapClientID 
	'CLMTR',								-- mapRecordType 
	NULL,									-- mapActionCode 
	NULL,									-- mapErrorCode 
	@key,									-- KeyField1 
	@key,									-- KeyField2 
	@key,									-- KeyField3 
	'TRAILER',								-- Record Type 
	@ClaimRecords,							-- Record Count 
	Convert(VarChar, @TotalAmount)			-- Total Amount Paid 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Payment Record Mapping 
*******************************************************************/ 
 
Set @varLogMsg = 'Payment Record Mapping - 1' 
 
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
	Field15) 
Select Distinct
	@intJobID,												-- mapJobID 
	@intJobRunLogID,										-- mapJobRunLogID 
	0,														-- mapDirectionFlag 
	@intSystemID,											-- mapSystemID 
	@intClientID,											-- mapClientID 
	'PAY',													-- mapRecordType 
	NULL,													-- mapActionCode 
	NULL,													-- mapErrorCode 
	CP.SubscriberID,										-- KeyField1 
	CP.ClaimID,												-- KeyField2 
	CP.ClaimPaymentID,										-- KeyField3 
	Case													-- Type of Benefit 
		When C.AdminAreaCode = 'SIL' Then 'SILTD' 
		When C.AdminAreaCode = 'SIS' Then 'SISTD' 
		Else C.AdminAreaCode 
	End,
	M.OCICurrentStatus,										-- Current Status 
	Replace(ME.SSN,'-',''),									-- SSN 
	Convert(VarChar(10), ME.BirthDate, 101),				-- Date of Birth 
	ME.GenderCode,											-- Gender 
	Case													-- ICD9 Code 
		When C.AdminAreaCode In ('SIL','SIS') Then CLI.PrimaryDiagnosisCode
		Else ''
	End,
--	Right ('000000000' + RTrim (C.ClaimId),9),				-- Claim Number 
	Case													-- Claim Number 
		When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1) 
		Else Replace(STR(C.SourceSystemClaimID, 9), ' ','0') 
	End, 
--	null,													-- Paid Date 
	Convert(VarChar(10), CPS.BatchCycleDate, 101),			-- Paid Date 
	Convert(VarChar(10), CP.PaymentPeriodBeginDate, 101),	-- Pay From Date 
	Convert(VarChar(10), CP.PaymentPeriodEndDate, 101),		-- Pay Through Date 
	NULL,													-- Gross Benefit Amount 
	CP.ClaimPaymentAmount,									-- Net Payment Amount 
	NULL,													-- Other Offsets 
	NULL,													-- SS Offsets 
	'UNM'													-- Source 
From DataIOClaimPayment CP 
Inner Join DataIOClaim C 
	On	CP.ClaimID = C.ClaimID 
	And CP.SubscriberID = C.SubscriberID 
	And CP.mapJobID = C.mapJobID 
Inner Join DataIOClaimPaymentStatus CPS 
	On	CP.ClaimID = CPS.ClaimID 
	And CP.ClaimPaymentID = CPS.ClaimPaymentID 
	And CP.SubscriberID = CPS.SubscriberID 
	And CP.mapJobID = CPS.mapJobID 
Inner Join DataIOMember ME 
	On	CP.SubscriberID = ME.SubscriberID 
	And CP.mapJobID = ME.mapJobID 
Inner Join DataIOClaimantInfo CLI 
	On	CP.SubscriberID = CLI.SubscriberID 
	And CP.ClaimID = CLI.ClaimID 
	And CP.mapJobID = CLI.mapJobID 
Inner Join DataIOClaimStatus CS 
	On	CP.SubscriberID = CS.SubscriberID 
	And CP.ClaimID = CS.ClaimID 
	And CP.mapJobID = CS.mapJobID 
Inner Join carOCIBASClaimStatusMapping M 
	On	M.BASEventCode = CS.ClaimStatusEventCode 
	And M.BASTypeCode = CS.ClaimStatusTypeCode 
	And M.BASReasonCode = CS.ClaimStatusReasonCode 
Where	CP.mapJobID = @intJobID 
	And CPS.BatchCycleDate Between @dtPayStart And @dtPayEnd 
	And CPS.ClaimPaymentStatusCode In ('ADV','PAID') 	
--    And CP.PayeeCustomerID	= CP.SubscriberID

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 

/*
/****************************************************************** 
 Payment Record Mapping - 2 - Paid Date
*******************************************************************/ 
 Update D 
	Set Field8 = Convert(VarChar(10), CPS.BatchCycleDate, 101)
From DataIOGeneric D 
Inner Join DataIOClaimPaymentStatus CPS 
	On	D.KeyField1 = CPS.SubscriberID 
	And D.KeyField2 = CPS.ClaimID 
	And D.KeyField3 = CPS.ClaimPaymentID 
	And D.mapJobID = CPS.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'PAY' 
	And CPS.BatchCycleDate Between @dtPayStart And @dtPayEnd 
*/

/****************************************************************** 
 Payment Record Mapping - 3 - Gross Benefit Amount 
*******************************************************************/ 
 
Set @varLogMsg = 'Payment Record Mapping - 2 - Gross Benefit Amount' 
 
Select	CPD.ClaimID,
		CPD.ClaimPaymentID,
		Sum(CPD.ComponentAmount) As Total
Into #PayTmp2 From DataIOGeneric D 
Inner Join DataIOClaimPaymentDetail CPD 
On		D.KeyField1 = CPD.SubscriberID 
	And D.KeyField2 = CPD.ClaimID 
	And D.KeyField3 = CPD.ClaimPaymentID 
	And D.mapJobID = CPD.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'PAY' 
	And CPD.ComponentCode In ('BB','PBB','RBB','MIN','ALLSRC','MISCAD') 
Group By CPD.ClaimID, CPD.ClaimPaymentID 
 
Update D 
	Set Field11 = Convert(VarChar, IsNull(P.Total, 0)) 
From DataIOGeneric D 
Inner Join #PayTmp2 P 
	On	D.KeyField2 = P.ClaimID 
	And D.KeyField3 = P.ClaimPaymentID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'PAY' 
 
Drop Table #PayTmp2 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Payment Record Mapping - 4 - Other Offsets 
*******************************************************************/ 
 
Set @varLogMsg = 'Payment Record Mapping - 3 - Other Offsets' 
 
Select	CPD.ClaimID,
		CPD.ClaimPaymentID,
		Sum(CPD.ComponentAmount) As Total
Into #PayTmp3 
From DataIOGeneric D 
Inner Join DataIOClaimPaymentDetail CPD 
	On	D.KeyField1 = CPD.SubscriberID 
	And D.KeyField2 = CPD.ClaimID 
	And D.KeyField3 = CPD.ClaimPaymentID 
	And D.mapJobID = CPD.mapJobID 
Inner Join basComponentRefTable CRef 
	On	CPD.ComponentCode = CRef.ComponentCode 
	And D.mapJobID = CRef.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'PAY' 
	And CRef.ComponentCategoryCode = 'OFF' 
	And CPD.ComponentCode Not In ('ERPSS','ERFSS','PSS','FSS','SSR') 
Group By CPD.ClaimID,
		CPD.ClaimPaymentID 
 
Update D 
	Set Field13 = Convert(VarChar, ISNULL(P.Total, 0)) 
From DataIOGeneric D 
Inner Join #PayTmp3 P 
	On	D.KeyField2 = P.ClaimID 
	And D.KeyField3 = P.ClaimPaymentID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'PAY' 
 
Drop Table #PayTmp3 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Payment Record Mapping - 5 - SS Offsets 
*******************************************************************/ 
 
Set @varLogMsg = 'Payment Record Mapping - 4 - SS Offsets' 
 
Select	CPD.ClaimID,
		CPD.ClaimPaymentID,
		Sum(CPD.ComponentAmount) As Total
Into #PayTmp4 
From DataIOGeneric D 
Inner Join DataIOClaimPaymentDetail CPD 
	On	D.KeyField1 = CPD.SubscriberID 
	And D.KeyField2 = CPD.ClaimID 
	And D.KeyField3 = CPD.ClaimPaymentID 
	And D.mapJobID = CPD.mapJobID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'PAY' 
	And CPD.ComponentCode In ('ERPSS','ERFSS','PSS','FSS','SSR') 
Group By CPD.ClaimID,
		CPD.ClaimPaymentID 
 
Update D 
	Set Field14 = Convert(VarChar, ISNULL(P.Total, 0)) 
From DataIOGeneric D 
Inner Join #PayTmp4 P 
	On	D.KeyField2 = P.ClaimID 
	And D.KeyField3 = P.ClaimPaymentID 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'PAY' 
 
Drop Table #PayTmp4 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Payment Trailer Mapping 
*******************************************************************/ 
 
Set @varLogMsg = 'Payment Trailer Mapping' 
 
Declare @PaymentRecords int 
Declare @PTotalAmount Decimal(12,2) 
 
Select @PaymentRecords = COUNT(*) 
From DataIOGeneric 
Where	mapJobID = @intJobID 
	And mapRecordType = 'PAY' 
 
Select @PTotalAmount = IsNull (Sum(Convert(Decimal(10,2), Field12)), 0) 
From DataIOGeneric 
Where	mapJobID = @intJobID 
	And mapRecordType = 'PAY' 
	And Field12 IS Not Null
 
Declare @Pkey VarChar(30) 
 
Select @Pkey = Convert(VarChar, getdate(), 121) 
Select @Pkey = Replace(@key, '-','') 
Select @Pkey = Replace(@key, ' ','') 
Select @Pkey = Replace(@key, ':','') 
Select @Pkey = Replace(@key, '.','') 
 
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
	Field3) 
Select
	@intJobID,							-- mapJobID 
	@intJobRunLogID,					-- mapJobRunLogID 
	0,									-- mapDirectionFlag 
	@intSystemID,						-- mapSystemID 
	@intClientID,						-- mapClientID 
	'PAYTR',							-- mapRecordType 
	NULL,								-- mapActionCode 
	NULL,								-- mapErrorCode 
	@Pkey,								-- KeyField1 
	@Pkey,								-- KeyField2 
	@Pkey,								-- KeyField3 
	'TRAILER',							-- Record Type 
	@PaymentRecords,					-- Record Count 
	Convert(VarChar, @PTotalAmount)		-- Total Amount Paid 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
/****************************************************************** 
 Formatting - Zero Padding 
*******************************************************************/ 
 
Set @varLogMsg = 'Formatting - Zero Padding' 
 
--Claim Records 
Update D 
	Set Field8 = Case When Field8 Is Null Then '0' Else Field8 End, 
		Field30 = Case When Field30 Is Null Then '0' Else Field30 End, 
		Field31 = Case When Field31 Is Null Then '0' Else Field31 End, 
		Field33 = Case When Field33 Is Null Then '0' Else Field33 End 
From DataIOGeneric D 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
 
Update D 
	Set Field8 =	Case 
						When Convert(MONEY, Field8) < 0 
						Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field8,2),'.',''),11),' ','0'),'-','0') 
						Else Replace(STR(Replace(Convert(MONEY,Field8,2),'.',''),12),' ','0') 
					End, 
		Field30 =	Case 
						When Convert(MONEY, Field30) < 0 
						Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field30,2),'.',''),11),' ','0'),'-','0') 
						Else Replace(STR(Replace(Convert(MONEY,Field30,2),'.',''),12),' ','0') 
					End, 
		Field31 =	Case 
						When Convert(MONEY, Field31) < 0 
						Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field31,2),'.',''),11),' ','0'),'-','0') 
						Else Replace(STR(Replace(Convert(MONEY,Field31,2),'.',''),12),' ','0') 
					End, 
		Field33 =	Case 
						When Convert(MONEY, Field33) < 0 
						Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field33,2),'.',''),11),' ','0'),'-','0') 
						Else Replace(STR(Replace(Convert(MONEY,Field33,2),'.',''),12),' ','0') 
					End 
From DataIOGeneric D 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'CLM' 
 
--Payment Records 
Update D 
	Set Field11 = Case When Field11 Is Null Then '0' Else Field11 End, 
		Field12 = Case When Field12 Is Null Then '0' Else Field12 End, 
		Field13 = Case When Field13 Is Null Then '0' Else Field13 End, 
		Field14 = Case When Field14 Is Null Then '0' Else Field14 End 
From DataIOGeneric D 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'PAY' 
 
Update D 
	Set Field11 =	Case 
						When Convert(MONEY, Field11) < 0 
						Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field11,2),'.',''),11),' ','0'),'-','0') 
						Else Replace(STR(Replace(Convert(MONEY,Field11,2),'.',''),12),' ','0') 
					End, 
		Field12 =	Case 
						When Convert(MONEY, Field12) < 0 
						Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field12,2),'.',''),11),' ','0'),'-','0') 
						Else Replace(STR(Replace(Convert(MONEY,Field12,2),'.',''),12),' ','0') 
					End, 
		Field13 =	Case 
						When Convert(MONEY, Field13) < 0 
						Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field13,2),'.',''),11),' ','0'),'-','0') 
						Else Replace(STR(Replace(Convert(MONEY,Field13,2),'.',''),12),' ','0') 
					End, 
		Field14 =	Case 
						When Convert(MONEY, Field14) < 0 
						Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field14,2),'.',''),11),' ','0'),'-','0') 
						Else Replace(STR(Replace(Convert(MONEY,Field14,2),'.',''),12),' ','0') 
					End 
From DataIOGeneric D 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType = 'PAY' 
 
--Trailer Records 
Update D 
	Set Field2 = Replace(STR(Replace(Convert(INT,Field2,2),'.',''),15),' ','0'), 
		Field3 =	Case 
						When Convert(MONEY, Field3) < 0 
						Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field3,2),'.',''),14),' ','0'),'-','0') 
						Else Replace(STR(Replace(Convert(MONEY,Field3,2),'.',''),15),' ','0') 
					End 
From DataIOGeneric D 
Where	D.mapJobID = @intJobID 
	And D.mapRecordType In ('PAYTR','CLMTR') 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
	Set @intError = 1 
	Goto ErrorHandler 
End 
 
Return 
 
ErrorHandler: 
	--Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	 
	-- Store the Error Message In the var 
	Select @varMessage =	Case @intError 
								When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
								Else 'General Error at ' + Cast(@intError As VarChar) 
							End 
	 
	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
	 
	/************************************************************************* 
	Log Error And Conclude Job Logging to mapDataProcessorMonitOr 
	*************************************************************************/ 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0 
	 
	RaisError(@varMessage, 16, 1) 
	 
	Return 
	 
End

go
dba.stagetodbo
go
