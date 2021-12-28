Create Procedure stage.sp_TCS_JobLogic_NexTier_FML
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
	Purpose	:	This Proc will run job-specific logic for the NextTier FML Feed

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	06-July-2021

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)
	Declare @dRunDate				Date
	Declare @iRunLogId				Int
	
	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22017
		SET		@intJobID 			= 6452
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varSPName	= OBJECT_NAME(@@PROCID)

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
			Set @dRunDate = GetDate()
		End
		Else
		Begin
			Set @dRunDate = Convert (Date, @vcRegValue)
		End

		Set @vcRegValue = Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8),@dRunDate,112) 
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Get RestoreArchiveFromLoadLogID
		*******************************************************************/
		Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'RestoreArchiveFromLoadLogID',
								@vcRegValue OUTPUT

		If (@vcRegValue Is Null)
		Begin
			Set @iRunLogId = -1
		End
		Else
		Begin
			Set @iRunLogId = Convert (Int, @vcRegValue)
		End

		Set @vcRegValue = Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@iRunLogId)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Build List of last sent records
		*************************************************************************/	
		Set @varLogMsg = 'Build List of last sent records'

		Select Distinct
			TLS.KeyField1,
			TLS.KeyField2,
			TLS.KeyField3,
			TLS.Field1,
			TLS.Field2,
			TLS.Field3,
			TLS.Field4,
			TLS.Field5,
			TLS.Field6,
			TLS.Field7,
			TLS.Field8,
			TLS.Field9,
			TLS.Field10,
			TLS.Field11,
			TLS.Field12,
			TLS.Field13,
			TLS.Field14
		Into #TmpLastSentRecords
		From ArchiveDataIOGenericFMLAHistory TLS
		Where TLS.mapJobID = @intJobID
			And TLS.mapRecordType = 'DT'
			And TLS.mapDirectionFlag = 0
			And	TLS.mapArchiveBeginLogID <= @iRunLogId
			And	TLS.mapArchiveEndLogID >= @iRunLogId

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)

		Create NonClustered Index ix_TmpLastSentRecords
		On #TmpLastSentRecords (KeyField1,KeyField2,KeyField3)
				
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Begin Date List
		*******************************************************************/
		Set @varLogMsg = 'Build Begin Date List'

		Select
			ClaimId,
			Min (BeginDate) As BeginDate
		Into #TmpBegin
		From DataIOComponentPayee
		Where	mapJobID = @intJobID
			And	ComponentCode IN ('BB','PBB','RBB','RHBB')
		Group By ClaimId

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)

		Create NonClustered Index idx1
		On #TmpBegin (ClaimId)
				
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update NPP Dates to Begin Date List
		*******************************************************************/
		Set @varLogMsg = 'Update NPP Dates to Begin Date List'

		Update #TmpBegin
			Set BeginDate = Npp.EndDate
		From #TmpBegin B
		Inner Join (Select	ClaimId, 
							Max (EndDate) As EndDate
					From DataIOClaimPaymentDetail
					Where	mapJobID = @intJobID
						And	ComponentCode IN ('NPP')
					Group By ClaimId) NPP
			On NPP.ClaimID = B.ClaimId

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - Leave = 9014
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Leave = 9014'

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
			Field14)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			Ev.EventID,																												-- KeyField1
			Case When ILA.EventId Is Null Then 
				Cast (Lv.PeriodID As VarChar)
			Else
				Cast (Lv.PeriodID As VarChar) + '-' + Cast (ILA.IntermittentAbsenceID As Varchar)
			End,																													-- KeyField2
			Lv.PeriodID,																											-- KeyField3
			Case When Emp.TaxPayerID = RTrim (IsNull (TCSDemo.EmployeeID,Emp.EmployeeID)) Then '' Else RTrim (IsNull (TCSDemo.EmployeeID,Emp.EmployeeID)) End,			-- XRefCode
			Case When Emp.TaxPayerID = RTrim (IsNull (TCSDemo.EmployeeID,Emp.EmployeeID)) Then '' Else RTrim (IsNull (TCSDemo.EmployeeID,Emp.EmployeeID)) End,		-- EmployeeNumber
			Rtrim (Emp.FirstName),																									-- FirstName
			Rtrim (Emp.LastName),																									-- LastName
			9014,																													-- Prop XRef Code
			Case
				When ILA.EventId Is Not Null Then Convert (VarChar,Cast (ILA.BeginDate As Date),23)
				Else Convert (VarChar,Cast (Lv.BeginDate As Date),23)
			End,																													-- EffectiveStartDate
			Case
				When ILA.EventId Is Not Null Then Convert (VarChar,Cast (ILA.BeginDate As Date),23)
				When Lv.EndDate = '3000-12-31' Then Convert (VarChar,Cast (Lv.BeginDate As Date),23)
				Else Convert (VarChar,Cast (Lv.EndDate As Date),23)
			End,																													-- EffectiveEndDate
			Null,																													-- OptionValue
			Case When ILA.EventId Is Null Then 
				Cast (Ev.EventID As VarChar) + '-' + Cast (Lv.PeriodId As VarChar)
			Else
				Cast (Ev.EventID As VarChar) + '-' + Cast (Lv.PeriodId As VarChar) + '-' + Cast (IntermittentAbsenceID As Varchar)
			End,																													-- Leave/Claim#-Period#:
			RL.LongDescription,																										-- Leave/Claim Reason:
			CL.LongDescription,																										-- Classification:
			Case
				When Lv.CurrentStatus = 'APPROVED-NON COUNT' Then 'APPROVED'
				When Lv.CurrentStatus = 'CANCELLED-ERROR' Then 'CANCELLED'
				Else Upper (Lv.CurrentStatus) 
			End,																													-- Leave Status (period level):
			Case Lv.PeriodTypeCode
				When 'RED' Then 'Reduced'
				When 'INT' Then 'Intermittent'
				Else 'Continuous'
			End,																													-- Claim/Leave Type:
			Convert (VarChar,Cast (Ev.RequestDate As Date),23)																		-- Original Received Date		
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventID = Ev.EventID
			And Cast (Lv.BeginDate As Date) <= @dRunDate
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = Emp.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Emp.TaxPayerID
			And TCSDemo.EmployeeIDType = 'EEID '
			And Emp.TaxPayerID <> TCSDemo.EmployeeID
		Inner Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Ev.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOFMLLeaveIntermittentAbsence ILA
			On	ILA.mapJobId = Ev.mapJobId
			And	ILA.EventId = Ev.EventId
			And	ILA.PeriodId = Lv.PeriodId
			And Lv.PeriodTypeCode = 'INT'
		Where Ev.mapJobId = @intJobID
			And (	ILA.EVentId Is Not Null
				 or Lv.PeriodTypeCode <> 'INT')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - Disability = 9012
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Disability = 9012'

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
			Field14)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			1,																														-- KeyField2
			9012,																													-- KeyField3
			Case When Replace (ME.SSN,'-','') = RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)) Then '' Else RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)) End,								-- XRefCode
			Case When Replace (ME.SSN,'-','') = RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)) Then '' Else RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)) End,								-- EmployeeNumber
			Rtrim (ME.NameFirst),																									-- FirstName
			Rtrim (ME.NameLast),																									-- LastName
			9012,																													-- Prop XRef Code
			Convert (VarChar(10),Coalesce (DateAdd (Day, Case When STD.UserEliminationDayQuantity = 0 Then 0 Else STD.UserEliminationDayQuantity * -1 + 1 End, STD.UserEliminationPeriodEndDate),
											DateAdd (Day, Case When STD.PlanEliminationQuantity = 0 Then 0 Else STD.PlanEliminationQuantity * -1 + 1 End, STD.PlanEliminationPeriodEndDate),
											DateAdd (dd,1,CLI.LastWorkDate)), 23),													-- EffectiveStartDate
--			Convert (VarChar,Coalesce  (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate,DateAdd (dd,1,CLI.LastWorkDate)),23),	-- EffectiveEndDate
			Convert (VarChar, dbo.mapminDate (CLI.DisabilityCertifyEndDate,Coalesce  (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate,DateAdd (dd,1,CLI.LastWorkDate))),23),		-- EffectiveEndDate

			Null,																													-- OptionValue
--			Cast (C.ClaimId As VarChar) + '-' + Cast (IsNull (NPP.NPPCount,1) As VarChar),											-- Leave/Claim#-Period#
			Cast (C.ClaimId As VarChar) + '-1',																						-- Leave/Claim#-Period#
			Case Cast (IA.DivisionID As Int)
				When 901 Then 'Paid Leave'
				Else 'Employee Health'
			End,																													-- Leave/Claim Reason:
			Case Cast (IA.DivisionID As Int)
				When 901 Then 'PLOA'
				Else 'STD'
			End,																													-- Classification:
			Case 
-- If BB/RBB Etc starts and no Elim Period Benefit then Cancel
				When IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate) < @dRunDate Then 'Closed'
				When CSCurr.ClaimStatusTypeCode = 'DECPEN' then 'Pending'
				When CSCurr.ClaimStatusTypeCode = 'PAYINP' then 'Approved'
				When CSCurr.ClaimStatusTypeCode = 'MUErr' then 'Cancelled'
				When CSCurr.ClaimStatusEventCode =  'CL' And CSCurr.ClaimStatusTypeCode = 'DENIAL' Then 'Denied'
				When CSCurr.ClaimStatusEventCode =  'CL' And CSCurr.ClaimStatusTypeCode = 'TERM' Then 'Closed'
				Else 'Pending'
			End,																													-- Leave Status (period level):
			'Continuous',																											-- Claim/Leave Type:
			Convert (VarChar,C.ClaimReceiveDate,23)																				-- Original Received Date		
		From DataIOClaim C
		Inner Join DataIOMember ME
			On	ME.SubscriberID = C.SubscriberID
			And ME.mapJobID = C.mapJobID
		Inner Join DataIOIndividualAgreement IA
			On	IA.SubscriberID = C.SubscriberID
			And IA.ClaimID = C.ClaimID
			And IA.mapJobID = C.mapJobID
		Left Join DataIOSTDClaimCoverage STD
			On	STD.mapJobId = C.mapJobId
			And STD.ClaimId = C.ClaimId
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
			And TCSDemo.EmployeeIDType = 'EEID '
			And Replace (ME.SSN,'-','') <> TCSDemo.EmployeeID
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join (Select ClaimId,
							ClaimStatusEventCode,
							ClaimStatusTypeCode,
							ClaimStatusReasonCode,
							ClaimStatusEffectiveDate,
							RowCreateDate,
							Row_Number () Over (Partition By ClaimId Order By RowCreateDate Desc) As Latest
					From DataIOClaimStatus
					Where mapJobID = @intJobID) As CSCurr
			On	CSCurr.ClaimID = C.ClaimID
			And CSCurr.Latest =1
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
/*
		Left Join (	Select Distinct
						CP.ClaimID,
						Count (Distinct CP.EndDate) + 1 As NPPCount
					From DataIOComponentPayee CP (NoLock)
					Inner Join DataIOClaimantInfo CLI
						On	CLI.ClaimID = CP.ClaimID
						And CLI.mapJobID = CP.mapJobID
					Where	CP.mapJobID = @intJobID
						And CP.ComponentCode = 'NPP'
						And CP.BeginDate <= CLI.DisabilityCertifyEndDate
					Group By CP.ClaimID) NPP
			On NPP.ClaimID = C.ClaimID
*/
		Where C.mapJobId = @intJobID
			And ( Coalesce (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate) Is Not Null
				or CLI.LastWorkDate Is Not Null)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - Pay = 9013
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Pay = 9013'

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
			Field14)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			Cast (IsNull (NPP.NPPCount,1) As VarChar),																				-- KeyField2
			9013,																													-- KeyField3
			Case When Replace (ME.SSN,'-','') = RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)) Then '' Else RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)) End,								-- XRefCode
			Case When Replace (ME.SSN,'-','') = RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)) Then '' Else RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)) End,								-- EmployeeNumber
			Rtrim (ME.NameFirst),																									-- FirstName
			Rtrim (ME.NameLast),																									-- LastName
			9013,																													-- Prop XRef Code
			Convert (VarChar,Beg.BeginDate,23),																						-- EffectiveStartDate
			Convert (VarChar,CLI.DisabilityCertifyEndDate,23),																		-- EffectiveEndDate
			Null,																													-- OptionValue
			Cast (C.ClaimId As VarChar) + '-' + Cast (IsNull (NPP.NPPCount,1) As VarChar),											-- Leave/Claim#-Period#:
			Case Cast (IA.DivisionID As Int)
				When 901 Then 'Paid Leave'
				Else 'Employee Health'
			End,																													-- Leave/Claim Reason:
			Case Cast (IA.DivisionID As Int)
				When 901 Then 'PLOA'
				Else 'STD'
			End,																													-- Classification:
			Case 
				When CSCurr.ClaimStatusTypeCode = 'DECPEN' then 'Pending'
				When CSCurr.ClaimStatusTypeCode = 'PAYINP' then 'Approved'
				When CSCurr.ClaimStatusTypeCode = 'MUErr' then 'Cancelled'
				When CSCurr.ClaimStatusEventCode =  'CL' And CSCurr.ClaimStatusTypeCode = 'DENIAL' Then 'Denied'
				When CSCurr.ClaimStatusEventCode =  'CL' And CSCurr.ClaimStatusTypeCode = 'TERM' Then 'Closed'
				Else 'Pending'
			End,																													-- Leave Status (period level):
			'Continuous',																											-- Claim/Leave Type:
			Convert (VarChar,C.ClaimReceiveDate,23)																					-- Original Received Date		
		From DataIOClaim C
		Inner Join DataIOMember ME
			On	ME.SubscriberID = C.SubscriberID
			And ME.mapJobID = C.mapJobID
		Inner Join DataIOIndividualAgreement IA
			On	IA.SubscriberID = C.SubscriberID
			And IA.ClaimID = C.ClaimID
			And IA.mapJobID = C.mapJobID
		Left Join DataIOSTDClaimCoverage STD
			On	STD.mapJobId = C.mapJobId
			And STD.ClaimId = C.ClaimId
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
			And TCSDemo.EmployeeIDType = 'EEID '
			And Replace (ME.SSN,'-','') <> TCSDemo.EmployeeID
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join (Select ClaimId,
							ClaimStatusEventCode,
							ClaimStatusTypeCode,
							ClaimStatusReasonCode,
							ClaimStatusEffectiveDate,
							RowCreateDate,
							Row_Number () Over (Partition By ClaimId Order By RowCreateDate Desc) As Latest
					From DataIOClaimStatus
					Where mapJobID = @intJobID) As CSCurr
			On	CSCurr.ClaimID = C.ClaimID
			And CSCurr.Latest =1
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Left Join (	Select Distinct
						CP.ClaimID,
						Count (Distinct CP.EndDate) + 1 As NPPCount
					From DataIOComponentPayee CP (NoLock)
					Inner Join DataIOClaimantInfo CLI
						On	CLI.ClaimID = CP.ClaimID
						And CLI.mapJobID = CP.mapJobID
					Where	CP.mapJobID = @intJobID
						And CP.ComponentCode = 'NPP'
						And CP.BeginDate <= CLI.DisabilityCertifyEndDate
					Group By CP.ClaimID) NPP
			On NPP.ClaimID = C.ClaimID
		Inner Join (Select ClaimId,
							ClaimStatusEventCode,
							ClaimStatusTypeCode,
							ClaimStatusReasonCode,
							ClaimStatusEffectiveDate,
							RowCreateDate,
							Row_Number () Over (Partition By ClaimId Order By RowCreateDate Desc) As Latest
					From DataIOClaimStatus
					Where mapJobID = @intJobID
					And ClaimStatusTypeCode = 'PAYINP') As CSApr
			On	CSApr.ClaimID = C.ClaimID
			And CSApr.Latest =1
		Inner Join #TmpBegin Beg
			On Beg.ClaimId = C.ClaimID
		Where C.mapJobId = @intJobID
			And Beg.BeginDate <= @dRunDate
			And Beg.BeginDate <= Convert (VarChar,CLI.DisabilityCertifyEndDate,23)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Set Leave/Claim Status
		*************************************************************************/	
		Set @varLogMsg = 'Set Leave/Claim Status'

		Update D
			Set D.Field12 =	Case
								When TLS.Field12 = 'Closed' Then 'Closed'
								When D.Field12 In ('Cancelled','Denied') And TLS.Field12 In ('Pending','Approved') Then 'Closed'
								Else D.Field12
							End
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords TLS
			On	TLS.KeyField1 = D.KeyField1
			And	TLS.KeyField2 = D.KeyField2
			And	TLS.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Create Cancel Row
		*************************************************************************/	
		Set @varLogMsg = 'Create Cancel Row'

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
			Field14)
		Select
			D.mapJobID,
			D.mapJobRunLogID,
			D.mapDirectionFlag,
			D.mapSystemID,
			D.mapClientID,
			D.mapRecordType,
			D.mapActionCode,
			D.mapErrorCode,
			TLS.KeyField1,
			TLS.KeyField2,
			TLS.KeyField3 + 'Canc',
			TLS.Field1,
			TLS.Field2,
			TLS.Field3,
			TLS.Field4,
			TLS.Field5,
			TLS.Field6,
			TLS.Field7,
			TLS.Field8,
			TLS.Field9,
			TLS.Field10,
			TLS.Field11,
			'Cancelled',
			TLS.Field13,
			TLS.Field14
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords TLS
			On	TLS.KeyField1 = D.KeyField1
			And	TLS.KeyField2 = D.KeyField2
			And	TLS.KeyField3 = D.KeyField3
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And (	D.Field1 <> TLS.Field1
				or D.Field5 <> TLS.Field5
				or D.Field6 <> TLS.Field6)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


		/*************************************************************************
		Update Option Value
		*************************************************************************/	
		Set @varLogMsg = 'Set Leave/Claim Status'

		Update D
			Set D.Field8 =	IsNull (Rtrim (Field9),'') + '/'
							+ IsNull (Rtrim (Field10),'') + '/'
							+ Case Field5
								When '9012' Then 'Elimination Period'
								When '9013' Then 'Pay'
								When '9014' Then 'FMLA'
							End + '/'
							+ IsNull (Rtrim (Field11),'') + '/'
							+ IsNull (Rtrim (Field12),'') + '/'
							+ IsNull (Rtrim (Field13),'') + '/'
							+ IsNull (Rtrim (Field14),'')
		From DataIOGenericFMLA D
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch

End
Go

Exec dba.stagetodbo
Go

