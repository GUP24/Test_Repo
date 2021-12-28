Create Procedure stage.sp_TCS_JobLogic_Aramark_P01_Payroll 
      ( 
       @intClientID    as int, 
       @intJobID      as int, 
       @intSystemID  as int, 
       @intJobRunLogID  as int, 
       @intTestMode    as int, 
       @intAuditMode    as int, 
       @intTrackChanges as int 
      ) 

As
Begin
 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for the Aramark P01 
 
Inputs  :   ClientID 
			JobID 
			TestMode 
			AuditMode 
			TrackChanges 
 
Returns :   None 
 
Authors : Sean Macklin			12-May-2011
 
History:  Jeremy Gannaway		08/30/2011 
			-Changes made to the Net Benefit Amount calculation
			
		  Jeremy Gannaway		09/13/2011
			-Changes made to Detail Record Mapping Join (replaced
			 ClaimPaymentRecordCreateTimestamp with ExtractDate)
			
		  Jeremy Gannaway		08/21/2014			QC# 195851
			-Changes made to include LastRunDate registry key
			 
Notes: 
 
*******************************************************************/ 
 
Declare @intError	int
Declare @varMessage	varchar(255) 
Declare @varSPName	varchar(50) 
 
Declare @varStoredProc	varchar(200) 
Declare @varLogMsg		varchar(500) 
Declare @vcRegValue		varchar(255) 
Declare @varDWGroupID	varchar(20) 
Declare @key			varchar(30) 
Declare @DetailRecords	int 
Declare @SumNetBenefitAmount Decimal(15,2)

Declare @RunDate		DateTime
Declare @LastRunDate	DateTime
Declare @StartDate		DateTime
Declare @EndDate		DateTime

/* 
	Declare @intClientID  int 
	Declare @intJobID   int 
	Declare @intJobRunLogID  int 
	Declare @intTestMode  int 
	Declare @intAuditMode  int 
	Declare @intTrackChanges int 
	Declare @intSystemID  as int
 
	Set @intClientID  = 20002 
	Set @intJobID    = 1581
	Set @intJobRunLogID  = -1 
	Set @intTestMode   = 1 
	Set @intAuditMode  = 0 
	Set @intTrackChanges = 0 
	Set @intSystemID  = 3
*/ 
 
Set @varStoredProc = 'sp_TCS_JobLogic_Aramark_P01_Payroll' 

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
	SET @runDate = GetDate()
End
Else
Begin
	Set @runDate = Convert (DateTime, @vcRegValue)
End

Set @vcRegValue = NULL

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
Set @varLogMsg = 'RunDate = ' + CONVERT(VARCHAR, @RunDate, 120)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin 
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
  Set Last Run Date
*******************************************************************/	
Set @varLogMsg = 'Set Last Run Date'	

Exec sp_mapGetDBRegValue @intClientID, 
						@intJobID, 
						'LastRunDate',
						@vcRegValue OUTPUT
							
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
Begin
	Set @StartDate = @RunDate - 7
	Set @EndDate = @RunDate - 1
End
Else
Begin
	Set @LastRunDate = Convert (DateTime, @vcRegValue)
	Set @StartDate = @LastRunDate
	Set @EndDate = @RunDate - 1
End

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
Set @varLogMsg = 'Period = ' + CONVERT(VARCHAR, @StartDate, 120) + ' - ' + CONVERT(VARCHAR, @EndDate, 120)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin 
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/****************************************************************** 
  Header Record Mapping 
*******************************************************************/ 
Set @varLogMsg = 'Header Record Mapping' 

Select @key = 'H'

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
	@intJobID,											-- mapJobID 
	@intJobRunLogID,									-- mapJobRunLogID 
	0,													-- mapDirectionFlag 
	@intSystemID,										-- mapSystemID 
	@intClientID,										-- mapClientID 
	'HD',												-- mapRecordType 
	NULL,												-- mapActionCode 
	NULL,												-- mapErrorCode 
	@key,												-- KeyField1 
	@key,												-- KeyField2 
	@key,												-- KeyField3
	'H',												--RecordType
	'UNUM_FSS.txt',										--FileName
	Replace (Convert (VarChar(10),@RunDate,101),'/',''),	--DateofExtract
	Replace (Convert (VarChar(10),@StartDate,101),'/',''),	--PayrollStartDate
	Replace (Convert (VarChar(10),@EndDate,101),'/','')	--PayrollEndDate

If @@ERROR != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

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
	Field33,
	Field34,
	Field35,
	Field36,
	Field37)
Select Distinct
	@intJobID,												-- mapJobID 
	@intJobRunLogID,										-- mapJobRunLogID 
	0,														-- mapDirectionFlag 
	@intSystemID,											-- mapSystemID 
	@intClientID,											-- mapClientID 
	'DT',													-- mapRecordType 
	NULL,													-- mapActionCode 
	NULL,													-- mapErrorCode 
	CL.SubscriberID,										-- KeyField1 
	CL.ClaimID,												-- KeyField2 
	CPay.ClaimPaymentId,									-- KeyField3 
	'000000000',											-- SSN
	Case
		When Len(IsNull (ICI.EmployeeId,'')) <> 8 Then ELIG.EmployeeId
		Else ICI.EmployeeId
	End,													-- EmployeeID
	Me.NameLast,											-- LastName
	Me.NameFirst,											-- FirstName
	Me.GenderCode,											-- Gender
	Convert (VarChar, Me.BirthDate, 101),					-- DateofBirth
	RTrim (Me.Address1) + ' ' + RTrim (Me.Address2),		-- Address
	Me.City,												-- City
	Me.State,												-- State
	Me.ZIP,													-- Zip
	Me.Country,												-- Country
	Null,													-- PhoneNumber
	Convert (VarChar, ICI.EmployeeHireDate, 101),			-- DateofHire
	ELIG.WorkStateProvince,									-- WorkState
	IA.PolicyID,											-- PolicyNumber
	IA.DivisionID,											-- DivisionNumber
	Null,													-- DivisionName
	CI.JobTitleText,										-- JobTitle
	Left (CI.WorkLevelCode,1),								-- WorkType
	Cl.ClaimId,												-- ClaimNumber
	RTrim (bIN.LastName) + ', ' + RTrim (bIN.FirstName),	-- DisabilityBenefitSpecialist
	Case CL.AdminAreaCode
		When 'SIS' Then 'SISTD'
		When 'SIL' Then 'SILTD'
	End,													-- TypeofBenefit
	CI.OccupationRelatedCode,								-- WorkRelated
	Convert (VarChar, CI.LastWorkDate,101),					-- LastDayWorked
	Convert (VarChar, CI.DisabilityBeginDate,101),				-- DateofDisability
	Convert (VarChar, CL.ClaimReceiveDate,101),				-- DateClaimReceived
	Convert (VarChar, CI.DisabilityCertifyEndDate,101),		-- CertifiedThrough
	CS.ClaimStatusEventCode,								-- CurrentStatusEvent
	CSRT.STDMajorStatusCode,								-- CurrentClaimStatus
	CSM.Description,										-- ClaimStatusReason
	Case
		When CSM.EventCode = 'CL' And CSM.TypeCode <> 'MUERR' Then Convert (VarChar, CS.ClaimStatusEffectiveDate,101)
		When CSM.EventCode = 'CL' And CSM.TypeCode = 'MUERR' Then Null
		Else Convert (VarChar, IsNull ((Select Min (CPay2.PaymentPeriodBeginDate) From DataIOClaimPayment CPay2
									 Where	CPay2.SubscriberID = CPay.SubscriberID 
										and	CPay2.ClaimID = CPay.ClaimID 
										and	CPay2.mapJobID = CPay.mapJobID 
										and CPay2.PaymentTypeCode = 'RGR'
										and	CPay2.mapDirectionFlag = STD.mapDirectionFlag),CS.RowCreateDate),101)
	End,													-- CurrentClaimStatusDate
	Convert (VarChar, DateAdd (day, 1, IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 101),	-- BenefitBeginDate
	Convert (VarChar, IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate), 101),	 -- BenefitEndDate
	Convert (VarChar, CPay.PaymentPeriodBeginDate,101),		-- PayPeriodBeginDate
	Convert (VarChar, CPay.PaymentPeriodEndDate,101),			-- PayPeriodEndDate
	Convert (VarChar, CI.PartTimeRTWDate,101),					-- PTRTWdate
	Convert (VarChar, CI.FullTimeRTWDate,101)					-- FTRTWdate
From DataIOClaim CL
Inner Join DataIOIndividualAgreement IA
	On		CL.SubscriberID = IA.SubscriberID
		and CL.ClaimID = IA.ClaimID
		and CL.mapJobID = IA.mapJobID	
		and	CL.mapDirectionFlag = IA.mapDirectionFlag 
Inner Join DataIOClaimStatus CS 
	On		CL.SubscriberID = CS.SubscriberID 
		and	CL.ClaimID = CS.ClaimID 
		and	CL.mapJobID = CS.mapJobID 
		and	CL.mapDirectionFlag = CS.mapDirectionFlag 
Inner Join DataIOMember ME
	On		CL.SubscriberID = ME.SubscriberID 
		and	CL.mapJobID = ME.mapJobID 
		and	CL.mapDirectionFlag = ME.mapDirectionFlag 
Inner Join DataIOClaimantInfo CI 
	On		CL.SubscriberID = CI.SubscriberID 
		and	CL.ClaimID = CI.ClaimID 
		and	CL.mapJobID = CI.mapJobID 
		and	CL.mapDirectionFlag = CI.mapDirectionFlag 
Left Outer Join DataIOSTDClaimCoverage STD 
	On		CL.SubscriberID = STD.SubscriberID 
		and	CL.ClaimID = STD.ClaimID 
		and	CL.mapJobID = STD.mapJobID 
		and	CL.mapDirectionFlag = STD.mapDirectionFlag 
Inner Join DataIOClaimPayment CPay 
	On		CL.SubscriberID = CPay.SubscriberID 
		and	CL.ClaimID = CPay.ClaimID 
		and	CL.mapJobID = CPay.mapJobID 
		and	CL.mapDirectionFlag = STD.mapDirectionFlag 
		And Convert (Char(10),CPay.ExtractDate,112) >= Convert (Char(10),@StartDate,112)
		And Convert (Char(10),CPay.ExtractDate,112) <= Convert (Char(10),@EndDate,112)
		--And Convert (Char(10),CPay.ClaimPaymentRecordCreateTimestamp,112) >= Convert (Char(10),@StartDate,112)
		--And Convert (Char(10),CPay.ClaimPaymentRecordCreateTimestamp,112) <= Convert (Char(10),@EndDate,112)
Inner Join DataIOInsuredClaimInfo ICI
	On		CL.SubscriberID = ICI.SubscriberID 
		and	CL.ClaimID = ICI.ClaimID 
		and	CL.mapJobID = ICI.mapJobID 
		and	CL.mapDirectionFlag = ICI.mapDirectionFlag 
Inner Join carOCIClaimStatusMapping CSM
	On		CSM.Typecode = CS.ClaimStatusTypeCode
		And CSM.ReasonCode = CS.ClaimStatusReasonCode
Inner Join basUser bU
	On		bU.mapClientID = CL.mapClientID
		And bU.mapJobID    = CL.mapJobId
		And bU.UserID      = CL.UserId
Inner Join basIndividualName bIN
	On		bIN.mapJobId = bU.mapJobId
		And BIN.CustomerId = bU.CustomerId
Left Outer Join basClaimStatusRefTable CSRT
	On		CSRT.mapClientID = CL.mapClientID
		And CSRT.mapJobID    = CL.mapJobId
		And CSRT.ClaimStatusEventCode = CS.ClaimStatusEventCode 
		And CSRT.ClaimStatusTypeCode = CS.ClaimStatusTypeCode
		And CSRT.ClaimStatusReasonCode = CS.ClaimStatusReasonCode
Left Outer Join DataIOTCSDemo ELIG 
	On	CL.mapJobID = ELIG.mapJobID 
	And (   (ICI.EmployeeId = ELIG.EmployeeId And Len(IsNull (ICI.EmployeeId,'')) = 8)
		 or (Replace(ME.SSN,'-','') = ELIG.EmployeeTaxPayerId And Len(IsNull (ICI.EmployeeId,'')) <> 8))
Where CL.mapJobID = @intJobID 
	And CL.mapDirectionFlag = 0 

If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
  Record Mapping - 1 - Update Gross Benefit Amount
*******************************************************************/ 
Set @varLogMsg = 'Record Mapping - 1 - Update Gross Benefit Amount' 

Select
	CPD.ClaimId,
	CPD.ClaimPaymentId,
	Sum (CPD.ComponentAmount) As ComponentAmount
Into #TmpSumGrossAmounts
From DataIOGeneric  DO
Inner Join DataIOClaimPaymentDetail CPD 
	On		CPD.SubscriberID = DO.KeyField1
		and CPD.mapJobID = DO.mapJobID 
		and CPD.ClaimID = DO.KeyField2 
		and CPD.ClaimPaymentId = DO.KeyField3
		and CPD.mapDirectionFlag = 0
Inner Join basComponentRefTable CRef
	On		CPD.ComponentCode = CRef.ComponentCode
		And	DO.mapJobID = CRef.mapJobID
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'
	And (   CPD.ComponentCode In ('STDSIB','MIN','ALLSRC')
		 or CRef.ComponentCategoryCode In ('ADD','BEN')
		 or CRef.BasicBenefitIndicatorCode = 'Y')
Group By CPD.ClaimId, CPD.ClaimPaymentId

Update DataIOGeneric 
	Set Field38 = ComponentAmount
From DataIOGeneric  DO
Inner Join #TmpSumGrossAmounts Tmp
	On  Tmp.ClaimID = DO.KeyField2 
	and Tmp.ClaimPaymentId = DO.KeyField3
Where	DO.mapJobId = @intJobID 
	and	DO.mapRecordType = 'DT'

Drop Table #TmpSumGrossAmounts
	
If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
  Record Mapping - 2 - Update SS Offset Amount
*******************************************************************/ 
Set @varLogMsg = 'Record Mapping - 2 - Update SS Offset Amount' 

Select
	CPD.ClaimId,
	CPD.ClaimPaymentID,
	Max (CPD.ComponentCode) As ComponentCode,
	Min (CPD.BeginDate) As BeginDate,
	Max (CPD.EndDate) As EndDate,
	Sum (CPD.ComponentAmount) As ComponentAmount
Into #TmpSumSSAmounts
From DataIOGeneric  DO
Inner Join DataIOClaimPaymentDetail CPD 
	On		CPD.SubscriberID = DO.KeyField1
		and CPD.mapJobID = DO.mapJobID 
		and CPD.ClaimID = DO.KeyField2 
		and CPD.ClaimPaymentID = DO.KeyField3
		and CPD.mapDirectionFlag = 0
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'
	And CPD.ComponentCode In ('Pss', 'Fss', 'Ssr', 'Etss', 'Ssfa')
Group By CPD.ClaimId, CPD.ClaimPaymentId

Update DataIOGeneric 
	Set	Field39 = Tmp.ComponentCode,
		Field40 = Convert (VarChar, Tmp.BeginDate,101),
		Field41 = Convert (VarChar, Tmp.EndDate,101),
		Field42 = Tmp.ComponentAmount
From DataIOGeneric  DO
Inner Join #TmpSumSSAmounts Tmp
	On  Tmp.ClaimID = DO.KeyField2 
	and Tmp.ClaimPaymentID = DO.KeyField3
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'

Drop Table #TmpSumSSAmounts
	
If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
  Record Mapping - 3 - Update WC Offset Amount
*******************************************************************/ 
Set @varLogMsg = 'Record Mapping - 3 - Update WC Offset Amount' 

Select
	CPD.ClaimId,
	CPD.ClaimPaymentID,
	Max (CPD.ComponentCode) As ComponentCode,
	Min (CPD.BeginDate) As BeginDate,
	Max (CPD.EndDate) As EndDate,
	Sum (CPD.ComponentAmount) As ComponentAmount
Into #TmpSumWCAmounts
From DataIOGeneric  DO
Inner Join DataIOClaimPaymentDetail CPD 
	On		CPD.SubscriberID = DO.KeyField1
		and CPD.mapJobID = DO.mapJobID 
		and CPD.ClaimPaymentID = DO.KeyField3
		and CPD.ClaimID = DO.KeyField2 
		and CPD.mapDirectionFlag = 0
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'
	And CPD.ComponentCode In ('Wct', 'Wcp', 'Rgr')
Group By CPD.ClaimId, CPD.ClaimPaymentId

Update DataIOGeneric 
	Set	Field43 = Tmp.ComponentCode,
		Field44 = Convert (VarChar, Tmp.BeginDate,101),
		Field45 = Convert (VarChar, Tmp.EndDate,101),
		Field46 = Tmp.ComponentAmount
From DataIOGeneric  DO
Inner Join #TmpSumWCAmounts Tmp
	On  Tmp.ClaimID = DO.KeyField2 
	and Tmp.ClaimPaymentID = DO.KeyField3
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'

Drop Table #TmpSumWCAmounts
	
If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
  Record Mapping - 4 - Update SD Offset Amount
*******************************************************************/ 
Set @varLogMsg = 'Record Mapping - 4 - Update SD Offset Amount' 

Select
	CPD.ClaimId,
	CPD.ClaimPaymentID,
	Max (CPD.ComponentCode) As ComponentCode,
	Min (CPD.BeginDate) As BeginDate,
	Max (CPD.EndDate) As EndDate,
	Sum (CPD.ComponentAmount) As ComponentAmount
Into #TmpSumSDAmounts
From DataIOGeneric  DO
Inner Join DataIOClaimPaymentDetail CPD 
	On		CPD.SubscriberID = DO.KeyField1
		and CPD.mapJobID = DO.mapJobID 
		and CPD.ClaimID = DO.KeyField2 
		and CPD.ClaimPaymentID = DO.KeyField3
		and CPD.mapDirectionFlag = 0
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'
	And CPD.ComponentCode In ('SD', 'ERSD')
Group By CPD.ClaimId, CPD.ClaimPaymentId

Update DataIOGeneric 
	Set	Field47 = Tmp.ComponentCode,
		Field48 = Convert (VarChar, Tmp.BeginDate,101),
		Field49 = Convert (VarChar, Tmp.EndDate,101),
		Field50 = Tmp.ComponentAmount
From DataIOGeneric  DO
Inner Join #TmpSumSDAmounts Tmp
	On  Tmp.ClaimID = DO.KeyField2 
	and Tmp.ClaimPaymentID = DO.KeyField3
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'

Drop Table #TmpSumSDAmounts
	
If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
  Record Mapping - 5 - Update Other Offset Amount
*******************************************************************/ 
Set @varLogMsg = 'Record Mapping - 5 - Update Other Offset Amount' 

Select
	CPD.ClaimId,
	CPD.ClaimPaymentID,
	Max (CPD.ComponentCode) As ComponentCode,
	Min (CPD.BeginDate) As BeginDate,
	Max (CPD.EndDate) As EndDate,
	Sum (CPD.ComponentAmount) As ComponentAmount
Into #TmpSumOtherAmounts
From DataIOGeneric  DO
Inner Join DataIOClaimPaymentDetail CPD 
	On		CPD.SubscriberID = DO.KeyField1
		and CPD.mapJobID = DO.mapJobID 
		and CPD.ClaimID = DO.KeyField2 
		and CPD.ClaimPaymentID = DO.KeyField3
		and CPD.mapDirectionFlag = 0
Inner Join basComponentRefTable CRef
	On		CPD.ComponentCode = CRef.ComponentCode
		And	DO.mapJobID = CRef.mapJobID
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'
	And CPD.ComponentCode Not In ('Pss', 'Fss', 'Ssr', 'Etss', 'Ssfa', 'Wct', 'Wcp', 'Rgr', 'SD', 'ERSD')
	And	(   CRef.ComponentCategoryCode = 'OFF' 
		 or CPD.ComponentCode = 'PER')
Group By CPD.ClaimId, CPD.ClaimPaymentId

Update DataIOGeneric 
	Set	Field51 = Tmp.ComponentCode,
		Field52 = Convert (VarChar, Tmp.BeginDate,101),
		Field53 = Convert (VarChar, Tmp.EndDate,101),
		Field54 = Tmp.ComponentAmount
From DataIOGeneric  DO
Inner Join #TmpSumOtherAmounts Tmp
	On  Tmp.ClaimID = DO.KeyField2 
	and Tmp.ClaimPaymentID = DO.KeyField3
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'

Drop Table #TmpSumOtherAmounts
	
If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
  Record Mapping - 6 - Update Period Amounts
*******************************************************************/ 
Set @varLogMsg = 'Record Mapping - 6 - Update Period Amounts' 

Select
	CPD.ClaimId,
	CPD.ClaimPaymentID,
	Sum (Case When CPD.ComponentCode = 'Fit' Then CPD.ComponentAmount Else 0 End) As FederalTaxAmount,
	Sum (Case When CPD.ComponentCode in ('Mdtx', 'Mmdtx') Then CPD.ComponentAmount Else 0 End) As MedicareTaxAmount,
	Sum (Case When CPD.ComponentCode in ('Msstx', 'Sstx') Then CPD.ComponentAmount Else 0 End) As SSTaxAmount
Into #TmpSumPeriodAmounts
From DataIOGeneric  DO
Inner Join DataIOClaimPaymentDetail CPD 
	On		CPD.SubscriberID = DO.KeyField1
		and CPD.mapJobID = DO.mapJobID 
		and CPD.ClaimID = DO.KeyField2 
		and CPD.ClaimPaymentID = DO.KeyField3
		and CPD.mapDirectionFlag = 0
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'
	And CPD.ComponentCode In ('Fit', 'Mdtx', 'Mmdtx', 'Msstx', 'Sstx')
Group By CPD.ClaimId, CPD.ClaimPaymentId

Update DataIOGeneric 
	Set	Field56 = Tmp.FederalTaxAmount,
		Field57 = Tmp.MedicareTaxAmount,
		Field58 = Tmp.SSTaxAmount
From DataIOGeneric  DO
Inner Join #TmpSumPeriodAmounts Tmp
	On  Tmp.ClaimID = DO.KeyField2 
	and Tmp.ClaimPaymentID = DO.KeyField3
Where	DO.mapJobId = @intJobID 
	And DO.mapRecordType = 'DT'

Drop Table #TmpSumPeriodAmounts
	
If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
  Record Mapping - 7 - Update Net Benefit Amount
*******************************************************************/ 
Set @varLogMsg = 'Record Mapping - 7 - Update Net Benefit Amount'

Select
	CPD.ClaimId,
	CPD.ClaimPaymentID,
	Sum (CPD.ComponentAmount) As OverPayment
Into #TmpSumOverpayAmounts
From DataIOGeneric  DO
Inner Join DataIOClaimPaymentDetail CPD 
	On		CPD.SubscriberID = DO.KeyField1
		and CPD.mapJobID = DO.mapJobID 
		and CPD.ClaimID = DO.KeyField2 
		and CPD.ClaimPaymentID = DO.KeyField3
		and CPD.mapDirectionFlag = 0
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'
	And CPD.ComponentCode In ('OVPR')
Group By CPD.ClaimId, CPD.ClaimPaymentId

Update DataIOGeneric 
	Set	Field55 = Cast (IsNull (DO.Field38,0) As Decimal(15,2))
				+ Cast (IsNull (DO.Field42,0) As Decimal(15,2)) 
				+ Cast (IsNull (DO.Field46,0) As Decimal(15,2)) 
				+ Cast (IsNull (DO.Field50,0) As Decimal(15,2)) 
				+ Cast (IsNull (DO.Field54,0) As Decimal(15,2)) 
				+ Cast (IsNull (DO.Field56,0) As Decimal(15,2)) 
				+ Cast (IsNull (DO.Field57,0) As Decimal(15,2)) 
				+ Cast (IsNull (DO.Field58,0) As Decimal(15,2))
				+ Cast (IsNull (Tmp.OverPayment,0) As Decimal(15,2))
From DataIOGeneric  DO
Left Outer Join #TmpSumOverpayAmounts Tmp
	On  Tmp.ClaimID = DO.KeyField2 
	and Tmp.ClaimPaymentID = DO.KeyField3
Where	DO.mapJobId = @intJobID 
	and DO.mapRecordType = 'DT'

If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/******************************************************************
  Record Mapping - 8 - Division Name
*******************************************************************/

SET @varLogMsg = 'Record Mapping - 8 - Division Name'	
 
Update D
Set Field17 = RTrim(PD.FirstDivisionName) + ' ' + Rtrim(PD.SecondDivisionName)
From DataIOGeneric D
Inner Join DataIOPolicyDivision PD
	On		D.Field15 = PD.PolicyID
		And D.Field16 = PD.DivisionID
		And D.mapJobID = PD.mapJobID
Where	D.mapJobID = @intJobID
	And	D.mapRecordType = 'DT'

If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/******************************************************************
  Record Mapping - 9 - Format Zero Values
*******************************************************************/

SET @varLogMsg = 'Record Mapping - 9 - Format Zero Values'	
 
Update D
Set Field38 = Case When Field38 Is Null Then '0.00' Else Field38 End,
	Field42 = Case When Field42 Is Null Then '0.00' Else Field42 End,
	Field46 = Case When Field46 Is Null Then '0.00' Else Field46 End,
	Field50 = Case When Field50 Is Null Then '0.00' Else Field50 End,
	Field54 = Case When Field54 Is Null Then '0.00' Else Field54 End,
	Field55 = Case When Field55 Is Null Then '0.00' Else Field55 End,
	Field56 = Case When Field56 Is Null Then '0.00' Else Field56 End,
	Field57 = Case When Field57 Is Null Then '0.00' Else Field57 End,
	Field58 = Case When Field58 Is Null Then '0.00' Else Field58 End
From DataIOGeneric D
Where	D.mapJobID = @intJobID
	And	D.mapRecordType = 'DT'

If @@Error != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
  Trailer Record Mapping 
*******************************************************************/ 
Set @varLogMsg = 'Trailer Record Mapping' 

Select @key = 'T'
 
Select	@DetailRecords = Count(*),
		@SumNetBenefitAmount = Sum (Cast (Field55 As Decimal (15,2)))
From DataIOGeneric 
Where	mapJobID = @intJobID 
	and	mapJobRunLogID = @intJobRunLogID 
	and mapRecordType = 'DT'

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
Select Distinct 
	@intJobID,								-- mapJobID 
	@intJobRunLogID,						-- mapJobRunLogID 
	0,										-- mapDirectionFlag 
	@intSystemID,							-- mapSystemID 
	@intClientID,							-- mapClientID 
	'TR',									-- mapRecordType 
	NULL,									-- mapActionCode 
	NULL,									-- mapErrorCode 
	@key,									-- KeyField1 
	@key,									-- KeyField2 
	@key,									-- KeyField3
	'T',									-- RecordType
	Right ('        ' + Cast (@DetailRecords As varchar),8),		-- RecordCount
	Right ('           ' + Cast (@SumNetBenefitAmount As varchar),11)	-- TotalNetBenefitAmount

 
If @@ERROR != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
  Update LastRunDate Registry Key
*******************************************************************/ 
Set @varLogMsg = 'Update LastRunDate Registry Key' 

UPDATE mjr
SET Value = CONVERT(VARCHAR, @RunDate, 101)
FROM mapJobsRegistry mjr
WHERE mapJobsID = @intJobID
	AND KeyValue = 'LastRunDate'

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

Return 
 
ErrorHandler: 
	--Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
	-- Store the Error Message in the var 
	Select @varMessage = Case @intError 
							When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
							Else 'General Error at ' + Cast(@intError as varchar) 
						 End 
 
	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'') 
 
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
