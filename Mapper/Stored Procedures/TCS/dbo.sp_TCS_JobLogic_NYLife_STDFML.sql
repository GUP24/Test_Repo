Create Procedure stage.sp_TCS_JobLogic_NYLife_STDFML (
	@map_client_id Int,
	@map_job_id Int,
	@map_queue_id Int = 0,
	@debug BIT = 0)

As Begin

	/******************************************************
	Procedure : Master_Logic

	Purpose : This SP will Execute the customer logic steps for Job 2966.

	Input parameters : @client_id,@map_job_id ,@map_queue_id, @debug

	Output parameters : None

	Return code : None

	DepEndencies : None

	Revision history :

	Date Author Reference Change Description
	3/01/13 G FINN QC# Initial version

	*******************************************************/
	Declare @error_number Int
	Declare @log_message VarChar(2000)
	Declare @error_message VarChar(2000)
	Declare @sp_name VarChar(100)

	Declare @param_list VarChar(200)
	Declare @reg_value VarChar(200)
	Declare @run_Date Date
	Declare @reporting_period_End Date
	Declare @archive_queue_id int

	/*
	Declare @map_client_id Int
	Declare @map_job_id Int
	Declare @map_queue_id Int
	Declare @debug bit

	Set @map_client_id = 22034
	Set @map_job_id = 2966
	Set @map_queue_id = -1
	Set @debug = 0
	*/

	SELECT @sp_name = OBJECT_NAME(@@PROCID)

	Begin Try

		/******************************************************************
		Set Run Date
		*******************************************************************/
		Set @log_message = 'Set Run Date'

		Exec sp_mapGetDBRegValue @map_client_id, @map_job_id, 'JobRunDate', @reg_value Output

		If (@reg_value Is Null OR IsDate(@reg_value) = 0)
			Begin
				Set @run_Date = Convert (VarChar(10),GetDate(),112)
			End
		Else
			Begin
				Set @run_Date = Convert(DateTime, @reg_value)
			End

		Set @reg_value = Null

		Set @reporting_period_End = DateAdd(Day,-1,@run_Date)

		Set @log_message = @log_message + ' - ' + Cast(@run_Date As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Get Archive Queue ID
		*************************************************************************/
		Set @log_message = 'Get Archive Queue ID:'

		Exec sp_mapGetDBRegValue	@map_client_id,
									@map_job_id,
									'ArchiveQueueID',
									@reg_value Output

		Set @archive_queue_id = IsNull(@reg_value,-1)

		Set @log_message = @log_message + Cast(@archive_queue_id As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Create TCS Demo List
		*******************************************************************/
		Set @log_message = 'Create TCS Demo List'

		Select
			H.EmployeeTaxpayerID,
			H.EmployeeID
		Into #TmpTCSEmployees
		From ArchiveDataIOTCSDemoHistory H
		Inner join mapEmployers E
			On	e.mapEmployersId = H.mapClientId
		Where	H.mapClientID = (Select mapEmployersId From mapJobs mj Where mj.mapJobsID = @map_job_id)
			And H.mapDataChangeDate = (Select Max (mapDataChangeDate) From ArchiveDataIOTCSDemoHistory H2 Where H2.mapJobID = H.mapJobId And H2.EmployeeTaxpayerID = h.EmployeeTaxpayerID)

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Create Claim Reopen Dates Table
		*******************************************************************/
		Set @log_message = 'Create Claim Reopen Dates Table'

		Select
			ClaimId,
			Max (DateAdd (dd,1,EndDate)) As EndDate
		Into #TmpNpp
		From basClaimPaymentDetail
		Where mapJobID = @map_job_id
		and ComponentCode = 'NPP'
		Group By ClaimID

		Select
			ClaimID,
			BeginRowDate,
			ClaimStatusEventCode,
			ClaimStatusTypeCode,
			Row_Number() Over (Partition By ClaimId Order By BeginRowDate Desc) As SortOrder
		Into #TmpClaimStatus
		From transf_cra_stdfml_claim_status
		Where	mapjobid = @map_job_id
			And (	(ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'TERM')
				 or (ClaimStatusEventCode = 'OP' And (ClaimStatusTypeCode = 'DECPEN' or ClaimStatusTypeCode = 'RLREV'))
				 or (ClaimStatusEventCode = 'OP' And ClaimStatusTypeCode = 'PAYINP'))

		Select
			T1.ClaimID,
			Max (dbo.mapMaxDate (NPP.EndDate,IsNull (CP.PaymentPeriodBeginDate,Cast (Stuff (stuff(H.Field8,3,0,'/'),6,0,'/') As DateTime)))) As BeginRowDate
		Into #TmpReopenClaims
		From #TmpClaimStatus T1
		Inner Join #TmpClaimStatus T2
			On	T2.ClaimID = T1.ClaimID
			And T2.SortOrder = T1.SortOrder + 1
			And (	(T2.ClaimStatusEventCode = 'CL' And T2.ClaimStatusTypeCode = 'TERM')
				 or (T2.ClaimStatusEventCode = 'OP' And T2.ClaimStatusTypeCode = 'DECPEN'))
		Inner Join #TmpClaimStatus T3
			On	T3.ClaimID = T1.ClaimID
			And T3.SortOrder = 1
--			And T3.ClaimStatusTypeCode = 'PAYINP'
--			And T3.ClaimStatusTypeCode In ('PAYINP','TERM')
		Inner Join transf_cra_stdfml_claim CL
			On	CL.mapJobId = @map_job_id
			And CL.ClaimId = T1.ClaimId
		Left Join basClaimPayment CP
			On	CP.mapJobId = @map_job_id
			And CP.ClaimId = T1.ClaimId
			And CP.PaymentTypeCode = 'RGR'
			And CP.PaymentPeriodBeginDate <= T1.BeginRowDate
			And CP.PaymentPeriodEndDate >= T1.BeginRowDate
		Left Join History_cra_stdfml_generic H
			On	H.mapJobID = @map_job_id
			And H.mapRecordType = 'D'
			And H.KeyField1 = T1.ClaimID
			And H.KeyField2 = 'ZI'
			And H.KeyField3 = '09'
			And cast(field10 as date) >='01/01/2013'
			And mapArchiveBeginQueueID <= @archive_queue_id And mapArchiveEndQueueID >= @archive_queue_id
		Left Join #TmpNPP NPP
			On NPP.ClaimId = T1.ClaimId
		Where	T1.ClaimStatusEventCode = 'OP'
			And (T1.ClaimStatusTypeCode = 'PAYINP' or T1.ClaimStatusTypeCode = 'RLREV')
			And IsNull (CP.PaymentPeriodBeginDate,Cast (Stuff (stuff(H.Field8,3,0,'/'),6,0,'/') As DateTime) )Is Not Null
			And Not Exists (Select * From transf_cra_stdfml_comp_payee CP Where CP.mapJobID = @map_job_id And CP.ClaimId = T1.ClaimId And CP.ComponentCode = 'RBB')
			And	(   Exists (Select * From basClaimStatus  CS
							Where	CS.mapJobId = @map_job_id
								And CS.ClaimId = T1.ClaimId
								And BeginRowDate >= DateAdd (dd,-7,@Run_Date)
								And	CS.ClaimStatusEventCode = 'OP'
								And (CS.ClaimStatusTypeCode = 'PAYINP' or CS.ClaimStatusTypeCode = 'RLREV'))
				or T3.ClaimStatusTypeCode = 'PAYINP')
		Group By T1.ClaimID

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Create Leave Classifiaction List
		*******************************************************************/
		Set @log_message = 'Create Leave Classifiaction List'
/*
		Select
			LV.EventId,
			'Paid/Corporate' As LongDescription,
			Min (LV.BeginDate) As PaidBeginDate
		Into #TmpClassification
		From transf_cra_stdfml_leave LV
		Inner Join transf_cra_stdfml_leave_class CL
			On CL.mapJobID = LV.mapJobID
			And CL.ClassificationID = LV.ClassificationID
		Where	Lv.mapJobID = @map_job_id
			And CL.LongDescription Like '%Paid/Corporate%'
		Group By Lv.EventID
*/

		Select
			LV.EventId,
			'Paid/Corporate' As LongDescription,
			Min (LV.BeginDate) As PaidBeginDate,
			Max (DateAdd (dd,1,LV.EndDate)) As PaidEndDate
		Into #TmpClassification
		From transf_cra_stdfml_leave LV
		Inner Join transf_cra_stdfml_leave_class CL
			On CL.mapJobID = LV.mapJobID
			And CL.ClassificationID = LV.ClassificationID
		Where	Lv.mapJobID = @map_job_id
			And CL.LongDescription Like '%Paid/Corporate%'
			And LV.CurrentStatus = 'Approved'
		Group By Lv.EventID

		Update T
			Set T.PaidEndDate = CL.PaidEndDate
		From #TmpClassification T
		Inner Join (
				Select
					LV.EventId,
					Min (LV.BeginDate) As PaidEndDate
				From transf_cra_stdfml_leave LV
				Inner Join #TmpClassification T2
					On T2.EventID = LV.EventID
				Inner Join transf_cra_stdfml_leave_class CL
					On CL.mapJobID = LV.mapJobID
					And CL.ClassificationID = LV.ClassificationID
				Where	Lv.mapJobID = @map_job_id
					And CL.LongDescription Not Like '%Paid/Corporate%'
					And LV.CurrentStatus = 'Approved'
					And LV.BeginDate >= T2.PaidEndDate
				Group By Lv.EventID) CL
			On CL.EventID = T.EventID
	
		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Insert data to #TierList
		*******************************************************************/
		Set @log_message = 'Insert data to #TierList'

		Create Table #TierList (
			ClaimID Int,
			BeginDate DateTime,
			EndDate DateTime,
			AdviceToPayServiceBenefitPercent Decimal (12,2),
			PercentageDesc Int,
			BeginDateRank Int,
			EndDateRank Int)

		Insert Into #TierList
		Select
			CPO.ClaimId,
			CPO.BeginDate,
			CPO.EndDate,
			CPO.AdviceToPayServiceBenefitPercent,
			DENSE_RANK() Over (Partition By CPO.ClaimId Order By CPO.AdviceToPayServiceBenefitPercent Desc) As PercentageDesc,
			ROW_NUMBER() Over (Partition By CPO.ClaimId,CPO.AdviceToPayServiceBenefitPercent Order By CPO.AdviceToPayServiceBenefitPercent Desc, BeginDate Asc) As BeginDateRank,
			ROW_NUMBER() Over (Partition By CPO.ClaimId,CPO.AdviceToPayServiceBenefitPercent Order By CPO.AdviceToPayServiceBenefitPercent Desc, EndDate Desc) As EndDateRank
		From (	Select	PYE.ClaimId,
						PYE.BeginDate,
						PYE.EndDate,
						Round (100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 As AdviceToPayServiceBenefitPercent
				From transf_cra_stdfml_comp_payee PYE
				Left Join transf_cra_stdfml_claim STD
					On	STD.ClaimId = PYE.ClaimId
					And STD.mapJobId=PYE.mapJobID
				Where	PYE.componentcode in ('BB')
					And PYE.mapjobid=@map_job_id
			Union
				Select
					PYE.ClaimId,
					PYE.BeginDate,
					PYE.EndDate,
					ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 As AdviceToPayServiceBenefitPercent
				From transf_cra_stdfml_comp_payee_hst PYE
				Left Join transf_cra_stdfml_claim STD
					On	STD.ClaimId = PYE.ClaimId
					And STD.mapJobId=PYE.mapJobID
				Where	PYE.componentcode in ('BB')
					and PYE.mapjobid = @map_job_id) As CPO

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Insert data to #STDClaims
		*******************************************************************/
		Set @log_message = 'Insert data to #STDClaims'

		Create Table #STDClaims (
			MemberID VarChar(20),
			EmployeeID VarChar(20),
			FirstName VarChar (255),
			LastName VarChar (255),
			ClaimID VarChar(50),
			PayGroup VarChar(10),
			ElimEndDate DateTime,
			BenefitBeginDate DateTime,
			DisabilityBeginDate DateTime,
			DisabilityCertifyEndDate Datetime,
			ClaimStatusEventCode VarChar(10),
			ClaimStatusTypeCode VarChar(10) ,
			ClaimStatusReasonCode VarChar(10) ,
			MaternityClaim BIT,
			FMLEventID Int,
			IsApproved BIT,
			OCICurrentStatus VarChar(20),
			ApprovedThroughDate Date,
			ReopenDate DateTime)

		Insert Into #STDClaims
		Select Distinct
			ME.MemberID,
			Coalesce (TCSDemo.EmployeeID, TCSInd.EmployeeID, ICI.EmployeeID),
			ME.NameFirst,
			ME.NameLast,
			CL.ClaimID,
			CL.PayGroupID,
			CL.EliminationPeriodEndDate ,
			CL.BenefitBeginDate,
			CL.DisabilityBeginDate,
			CL.DisabilityCertifyEndDate,
			CL.CurrentClaimStatusEventCode,
			CL.CurrentClaimStatusTypeCode,
			CL.CurrentClaimStatusReasonCode,
			Case
				When (CL.PrimaryDiagnosisCode between '630' And '676' or CL.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27')) Then 1
				When (CD.PrimaryDiagnosisCode between '630' And '676' or CD.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27','O80','O26.9','O82')) Then 1
				Else 0
			End,
			STDClaim.EventID,
			CL.IsApproved,
			CL.OCICurrentStatus,
			CL.DisabilityCertifyEndDate,
			RC.BeginRowDate
		From transf_cra_stdfml_claim CL
		Inner Join transf_cra_stdfml_member ME
			On	CL.MemberID = ME.MemberID
			And CL.mapJobID = ME.mapJobID
		Left Join transf_cra_stdfml_tcs_demo TCSInd
			On	Replace(ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID
			And ME.mapJobID = TCSInd.mapJobID
		Left Join transf_cra_stdfml_event_claim STDClaim
			On	CL.mapJobId = STDClaim.mapJobId
			And CL.ClaimId=STDClaim.ClaimId
		Left Join basInsuredClaimInfo ICI
			On	ICI.mapJobID = CL.mapJobID
			And ICI.ClaimID = CL.ClaimID
		Left Outer Join #TmpTCSEmployees TCSDemo
			On	Replace(ME.SSN,'-','') = TCSDemo.EmployeeTaxPayerID
		Left Join #TmpReopenClaims RC
			On	RC.ClaimID = CL.ClaimId
		Left Join transf_cra_stdfml_event EV
			On	EV.EventID = STDClaim.EventID
			And EV.mapJobID = CL.mapJobID
		Inner Join BasClaimDiagnosis CD
			On	CD.mapJobID = CL.mapJobId
			And CD.SourceClaimID = CL.ClaimId
		Where	CL.mapJobID = @map_job_id
			And Replace(ME.SSN,'-','') <> Coalesce (TCSDemo.EmployeeID, TCSInd.EmployeeID, ICI.EmployeeID)

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Insert data to #Components
		*******************************************************************/
		Set @log_message = 'Insert data to #Components'

		Create Table #Components (
			ClaimID VarChar(20),
			ComponentCode VarChar(10),
			BeginDate DateTime,
			AdvicetoPayServicePercent Decimal (7,0))

		Insert Into #Components
		Select Distinct
			ClaimID,
			ComponentCode,
			BeginDate,
			Cast (AdvicetoPayServiceBenefitPercent As Decimal (7,0))
		From transf_cra_stdfml_comp_payee
		Where	mapJobID = @map_job_id
			And ComponentCode in ('RBB','EP')

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Update Claim Reopen Dates Table - Extended Leaves
		*******************************************************************/
		Set @log_message = 'Update Claim Reopen Dates Table - Extended Leaves'

		Select Distinct
			CL.ClaimID,
			Cast (Stuff (stuff(H.Field8,3,0,'/'),6,0,'/') As DateTime) As ExtendedDate
		Into #TmpExtended
		From #STDClaims CL
		Left Join #Components Comp
			On	CL.ClaimId=Comp.ClaimID
		Inner Join History_cra_stdfml_generic H
			On	H.mapJobID = @map_job_id
			And H.mapRecordType = 'D'
			And H.KeyField1 = CL.ClaimID
			And H.KeyField2 = 'ZI'
			And H.KeyField3 = '09'
			And cast(field10 as date) >='01/01/2013'
			And mapArchiveBeginQueueID <= @archive_queue_id And mapArchiveEndQueueID >= @archive_queue_id
		Where	CL.ClaimStatusEventCode <> 'CL'
			And CL.IsApproved=1
			And CL.PayGroup='001'
			And CL.MaternityClaim=0
			And IsNull (Comp.ComponentCode,'') <> 'RBB'
			And Replace(Convert(VarChar(20),Case
												When DatePart (dw,DateAdd (dd,1,CL.ApprovedThroughDate)) = 7 Then dateadd (dd,2,DateAdd (dd,1,CL.ApprovedThroughDate))
												When DatePart (dw,DateAdd (dd,1,CL.ApprovedThroughDate)) = 1 Then dateadd (dd,1,DateAdd (dd,1,CL.ApprovedThroughDate))
												Else DateAdd (dd,1,CL.ApprovedThroughDate)
											End,101),'/','') <> H.Field8

		Update CL
			Set ReopenDate = T.ExtendedDate
		From #STDClaims CL
		Inner Join #TmpExtended T
			On	T.ClaimID = CL.ClaimID

		Set @log_message = @log_message + ' ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Insert data to #FMLEvents
		*******************************************************************/
		Set @log_message = 'Insert data to #FMLEvents'

		Create Table #FMLEvents (
			EmployeeID VarChar(20),
			LastName VarChar (255),
			FirstName VarChar (255),
			EventID Int,
			EventStartDate Date,
			EventEndDate Date,
			ClassificationEventStartDate Date,
			ClassificationEventEndDate Date,
			EventStatus VarChar(10),
			ConfirmedRTWDate Date,
			RTWDate Date,
			ReasonForLeaveID Int,
			ReasonForLeaveDescription VarChar(100),
			STDClaimID Int,
			CurrentStatus VarChar(20))

		Insert Into #FMLEvents
		Select Distinct
			Coalesce (TCSDemo.EmployeeID, TCSInd.EmployeeID, ICI.EmployeeID),
			EM.LastName,
			EM.FirstName,
			LV.EventID,
			(	Select Top 1 LV2.BeginDate
				From transf_cra_stdfml_leave LV2
				Where	LV2.mapJobId = LV.mapJobId
					And LV2.EventId = LV.EventId
					And LV2.PeriodTypeCode = 'FULL'
					And LV2.CurrentStatus = 'Approved'
				Order By LV2.PeriodID),
			(	Select Top 1 LV2.EndDate
				From transf_cra_stdfml_leave LV2
				Where	LV2.mapJobId = LV.mapJobId
					And LV2.EventId = LV.EventId
					And LV2.PeriodTypeCode = 'FULL'
					And LV2.CurrentStatus = 'Approved'
				Order By LV2.PeriodID),
			(	Select Top 1 LV2.BeginDate
				From transf_cra_stdfml_leave LV2
				Where	LV2.mapJobId = LV.mapJobId
					And LV2.EventId = LV.EventId
					And LV2.PeriodTypeCode = 'FULL'
					And LV2.CurrentStatus = 'Approved'
					And LV2.ClassificationID = (Select Top 1 ClassificationID
												From transf_cra_stdfml_leave LV3
												Where	LV3.mapJobId = LV2.mapJobId
													And LV3.EventId = LV2.EventId
													And LV3.PeriodTypeCode = 'FULL'
													And LV3.CurrentStatus = 'Approved'
												Order By LV3.PeriodID Desc)
				Order By LV2.PeriodID),
			(	Select Top 1 LV2.EndDate
				From transf_cra_stdfml_leave LV2
				Where	LV2.mapJobId = LV.mapJobId
					And LV2.EventId = LV.EventId
					And LV2.PeriodTypeCode = 'FULL'
					And LV2.CurrentStatus = 'Approved'
					And LV2.ClassificationID = (Select Top 1 ClassificationID
												From transf_cra_stdfml_leave LV3
												Where	LV3.mapJobId = LV2.mapJobId
													And LV3.EventId = LV2.EventId
													And LV3.PeriodTypeCode = 'FULL'
													And LV3.CurrentStatus = 'Approved'
												Order By LV3.PeriodID Desc)
				Order By LV2.PeriodID),
			EV.OpenLeaveIndicatorCode,
			Case When EV.RTWDateTypeCode='C' Then EV.RTWDate End,
			EV.RTWDate,
			REAS.ID,
			REAS.ShortDescription,
			CL.ClaimID,
			LV.CurrentStatus
		From transf_cra_stdfml_leave LV
		Inner Join transf_cra_stdfml_event EV
			On	LV.EventID = EV.EventID
			And LV.mapJobID = EV.mapJobID
		Inner Join transf_cra_stdfml_leave_rsn REAS
			On	EV.ReasonForLeaveID = REAS.ID
			And EV.mapJobID = REAS.mapJobID
		Inner Join transf_cra_stdfml_employee EM
			On	EM.PartyID = EV.EmployeePartyID
			And EM.mapJobID = @map_job_id
		Left Join transf_cra_stdfml_tcs_demo TCSInd
			On	Replace(EM.TaxPayerID,'-','') = TCSInd.EmployeeTaxPayerID
			And TCSInd.mapJobID=@map_job_id
		Left Join #STDClaims CL
			On	EV.EventID = CL.FMLEventID
		Left Join basInsuredClaimInfo ICI
			On	ICI.mapJobID = LV.mapJobID
			And ICI.ClaimID = CL.ClaimID
		Left Outer Join #TmpTCSEmployees TCSDemo
			On	Replace(EM.TaxPayerID,'-','') = TCSDemo.EmployeeTaxPayerID
		Where	LV.mapJobID=@map_job_id
			And LV.PeriodTypeCode = 'FULL'
			And Replace(EM.TaxPayerID,'-','') <> Coalesce (TCSDemo.EmployeeID, TCSInd.EmployeeID, ICI.EmployeeID)

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)

		Update F
			Set EmployeeId = Grp.EmployeeId
		From #FMLEvents F
		Inner Join (Select
						EventID,
						Max (EmployeeID) As EmployeeId
					From #FMLEvents
					Group By EventID) Grp
			On	Grp.EventID = F.EventID

		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Insert data to #Actions
		*******************************************************************/
		Set @log_message = 'Insert data to #Actions'

		Create Table #Actions (
			ClaimOrEventID Int,
			ActionType CHAR(2),
			ReasonForAction VarChar(50),
			BeginDate DateTime,
			EmployeeID VarChar(20),
			FirstName VarChar(30) ,
			LastName VarChar(30))

		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		CLAIMS - Elimination Period Records < 2013
		*******************************************************************/
		Set @log_message = 'CLAIMS - Elimination Period Records < 2013 '

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			Case When CL.PayGroup='001' Then 'ZG' Else 'ZI' End,
			Case When CL.PayGroup='001' Then '01' Else '10' End,
			IsNull (CL.ReopenDate,DateAdd(Day,-6,CL.ElimEndDate)),
			CL.EmployeeID,
			CL.FirstName,
			CL.LastName
		From #STDClaims CL
		Where	CL.DisabilityBeginDate < '01/01/2013'
			And CL.DisabilityBeginDate < CL.BenefitBeginDate

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		CLAIMS - Elimination Period Records >= 2013
		*******************************************************************/
		Set @log_message = 'CLAIMS - Elimination Period Records >= 2013'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			Case When CL.PayGroup='001' Then 'ZG' Else 'ZI' End,
			Case When CL.PayGroup='001' Then '05' Else '10' End,
			Case
				When CL.ElimEndDate >= CL.ReopenDate Then IsNull (CL.ReopenDate,DateAdd(Day,-6,CL.ElimEndDate))
				Else DateAdd(Day,-6,CL.ElimEndDate)
			End,
			CL.EmployeeID,
			CL.FirstName,
			CL.LastName
		From #STDClaims CL
		Left Join #Components Comp
			On	CL.ClaimId=Comp.ClaimID
		Where	CL.DisabilityBeginDate >= '01/01/2013'
			And CL.DisabilityBeginDate < CL.BenefitBeginDate

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		CLAIMS - Open Not Approved Paid Claim Actions
		*******************************************************************/
		Set @log_message = 'CLAIMS - Open Not Approved Paid Claim Actions'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			'ZI',
			'09',
			DateAdd (dd,1,CL.ApprovedThroughDate),
			CL.EmployeeID,
			CL.FirstName,
			CL.LastName
		From #STDClaims CL
		Left Join #Components Comp
			On	CL.ClaimId=Comp.ClaimID
		Where	CL.OCICurrentStatus <> 'Closed'
			And CL.IsApproved=1
			And CL.PayGroup='001'
--			And CL.MaternityClaim=0
			And IsNull (Comp.ComponentCode,'') <> 'RBB'


		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		CLAIMS - Unapproved Elimination Period Records >= 2013
		*******************************************************************/
		Set @log_message = 'CLAIMS - Unapproved Elimination Period Records >= 2013'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			'ZI',
			'09',
			DateAdd (dd,1,CL.ElimEndDate),
			CL.EmployeeID,
			CL.FirstName,
			CL.LastName
		From #STDClaims CL
		Left Join #Components Comp
			On	CL.ClaimId=Comp.ClaimID
		Left Join #FMLEvents FML
			On	CL.FMLEventID=FML.EventID
		Where	CL.DisabilityBeginDate >= '01/01/2013'
			And CL.DisabilityBeginDate < CL.BenefitBeginDate
			And CL.IsApproved=0
			And CL.PayGroup='001'
			And FML.ConfirmedRTWDate Is Null
			And IsNull (DateDiff (dd,DisabilityBeginDate,DisabilityCertifyEndDate),8) > 7

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		CLAIMS - Closed Claims with no FML RTW Date
		*******************************************************************/
		Set @log_message = 'CLAIMS - Closed Claims with no FML RTW Date'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			'ZI',
			'09',
			DateAdd (dd,1,CL.ApprovedThroughDate),
			CL.EmployeeID,
			CL.FirstName,
			CL.LastName
		From #STDClaims CL
		Left Join #FMLEvents FML
			On	CL.FMLEventID=FML.EventID
		Where	CL.OCICurrentStatus = 'Closed'
			And FML.CurrentStatus = 'Approved'
			And FML.ConfirmedRTWDate Is Null
--			And CL.MaternityClaim=0

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/***********************************************************************************
		CLAIMS - Open Approved Claims < 2013
		************************************************************************************/
		Set @log_message = 'CLAIMS - Open Approved Claims < 2013'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			'ZG',
			Case
				When (CL.FMLEventID Is Not Null And CL.MaternityClaim = 0) Then '01'
				When CL.MaternityClaim = 1 Then '02'
				When (CL.FMLEventID Is Null And CL.MaternityClaim = 0) Then '03'
			End,
			IsNull (CL.ReopenDate,CL.BenefitBeginDate),
			CL.EmployeeID,
			CL.FirstName,
			CL.LastName
		From #STDClaims CL
		Where	CL.DisabilityBeginDate < '01/01/2013'
			And CL.IsApproved = 1

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/***********************************************************************************
		CLAIMS - Open Approved Claims >= 2013 (Non Maternity)
		************************************************************************************/
		Set @log_message = 'CLAIMS - Open Approved Claims >= 2013 (Non Maternity)'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			'ZG',
			Case
				When (CL.FMLEventID Is NOT Null) Then '06'
				When (CL.FMLEventID Is Null) Then '08'
			End,
			Case
				When CMP.EndDate >= CL.ReopenDate And CMP.BeginDate <= CL.ReopenDate Then IsNull (CL.ReopenDate,CMP.BeginDate)
				Else CMP.BeginDate
			End,
			CL.EmployeeID,
			CL.FirstName,
			CL.LastName
		From #STDClaims CL
		Inner Join #TierList CMP
			On	CL.ClaimID = CMP.ClaimID
		Where	CL.DisabilityBeginDate > '12/31/2012'
			And CMP.AdviceToPayServiceBenefitPercent = '1.00'
			And CL.IsApproved=1
			And CMP.BeginDate <= CL.ApprovedThroughDate
			And CL.MaternityClaim = 0

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/***********************************************************************************
		CLAIMS - Open Approved Claims >= 2013 (Maternity)
		************************************************************************************/
		Set @log_message = 'CLAIMS - Open Approved Claims >= 2013 (Maternity)'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			'ZG',
			'07',
			Case
				When CMP.EndDate >= CL.ReopenDate And CMP.BeginDate <= CL.ReopenDate Then IsNull (CL.ReopenDate,CMP.BeginDate)
				Else CMP.BeginDate
			End,
			CL.EmployeeID,
			CL.FirstName,
			CL.LastName
		From #STDClaims CL
		Inner Join #TierList CMP
			On	CL.ClaimID = CMP.ClaimID
		Left Join #Components Comp
			On	CL.ClaimId=Comp.ClaimID
		Where	CL.DisabilityBeginDate > '12/31/2012'
			And CMP.AdviceToPayServiceBenefitPercent = '1.00'
			And CL.IsApproved=1
			And CMP.BeginDate <= CL.ApprovedThroughDate
			And CL.MaternityClaim = 1

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/***********************************************************************************
		CLAIMS - Open Approved Claims >= 2013
		************************************************************************************/
		Set @log_message = 'CLAIMS - Open Approved Claims >= 2013'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			'ZG',
			Case
				When (CL.FMLEventID Is NOT Null And CL.MaternityClaim = 0) Then '09'
				When CL.MaternityClaim = 1 Then '10'
				When (CL.FMLEventID Is Null And CL.MaternityClaim = 0) Then '11'
			End,
			Case
				When CMP.EndDate >= CL.ReopenDate And CMP.BeginDate <= CL.ReopenDate Then IsNull (CL.ReopenDate,CMP.BeginDate)
				Else CMP.BeginDate
			End,
			CL.EmployeeID ,
			CL.FirstName,
			CL.LastName
		From #STDClaims CL
		Inner Join #TierList CMP
			On	CL.ClaimID = CMP.ClaimID
		Left Join #Components Comp
			On	CL.ClaimId=Comp.ClaimID
		Where	CL.DisabilityBeginDate > '12/31/2012'
			And CMP.AdviceToPayServiceBenefitPercent = '0.75'
			And CL.IsApproved=1
			And CMP.BeginDate <= CL.ApprovedThroughDate
			And IsNull (Comp.ComponentCode,'') <> 'RBB'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/***********************************************************************************
		FML - Open FML Actions which are Paid For a period of Time
		************************************************************************************/
		Set @log_message = 'FML - Open FML Actions which are Paid For a period of Time'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			FML.EventID,
			'ZG',
			Case When (FML.ClassificationEventStartDate <'01/01/2013') Then '01' Else RSN.ZGCode End,
			Case When ReasonForLeaveDescription In ('NEWBORN/MOTHER','NEWBORN/PATERNITY') Then CL.PaidBeginDate
				Else FML.ClassificationEventStartDate
			End,
			FML.EmployeeID ,
			FML.FirstName,
			FML.LastName
		From #FMLEvents FML
		Inner Join CARNYLifeReasonCodes RSN
			On	FML.ReasonForLeaveDescription = RSN.DescriptiOn
			And RSN.ZGCode Is NOT Null
		Left Join #TmpClassification CL
			On CL.EventID = FML.EventID
		Where	/*FML.ClassificationEventStartDate <= @reporting_period_End
			And */FML.CurrentStatus = 'Approved'
			And (ReasonForLeaveDescription Not In ('NEWBORN/MOTHER','NEWBORN/PATERNITY') or CL.LongDescription Like '%Paid/Corporate%')
--			And (ReasonForLeaveDescription <> 'NEWBORN/MOTHER' or CL.LongDescription Like '%Paid/Corporate%')

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		FML - FML Only Actions (i.e. no Claims And Unpaid)
		*******************************************************************/
		Set @log_message = 'FML - FML Only Actions (i.e. no Claims And Unpaid)'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			FML.EventID,
			'ZI',
			RSN.ZICode,
			Case When ReasonForLeaveDescription In ('NEWBORN/MOTHER','NEWBORN/PATERNITY') And TC.LongDescription Like '%Paid/Corporate%' Then
				TC.PaidEndDate
			Else
				FML.EventStartDate
			End,
			FML.EmployeeID,
			FML.FirstName,
			FML.LastName
		From #FMLEvents FML
		Inner Join CARNYLifeReasonCodes RSN
			On	FML.ReasonForLeaveDescription = RSN.Description
		Left Join #STDClaims CL
			On	CL.ClaimId = FML.STDClaimID
		Left Join #TmpClassification TC
			On TC.EventID = FML.EventID
		Where	DateDiff (dd,FML.EventStartDate,FML.EventEndDate) > 4
			And FML.CurrentStatus = 'Approved'
			And FML.STDClaimID Is Null
			And (	 FML.ReasonForLeaveDescription='NEWBORN/MOTHER'
				 or (FML.ReasonForLeaveDescription NOT IN ('NEWBORN/PATERNITY') And FML.EventStartDate <=@reporting_period_End))
			And RSN.ZICode Is Not Null
			And (FML.ConfirmedRTWDate Is Null
				 or Case When ReasonForLeaveDescription In ('NEWBORN/MOTHER','NEWBORN/PATERNITY') And TC.LongDescription Like '%Paid/Corporate%' Then
						TC.PaidEndDate
					Else
						FML.EventStartDate
					End > FML.ConfirmedRTWDate)
			
		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		FML - Closed FML Only Actions (i.e. no Claims And Unpaid)
		*******************************************************************/
		Set @log_message = 'FML - Closed FML Only Actions (i.e. no Claims And Unpaid)'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			FML.EventID,
			'ZJ',
			RSN.ZJCode,
			FML.ConfirmedRTWDate,
			FML.EmployeeID ,
			FML.FirstName,
			FML.LastName
		From #FMLEvents FML
		Inner Join CARNYLifeReasonCodes RSN 
			On	FML.ReasonForLeaveDescription = RSN.Description
		Left Join #STDClaims CL
			On	CL.ClaimId = FML.STDClaimID
		Where	FML.ConfirmedRTWDate Is Not Null
			And FML.STDClaimID Is Null
			And FML.ReasonForLeaveDescription <> 'NEWBORN/PATERNITY'
			And FML.CurrentStatus = 'Approved'
--			And FML.ReasonForLeaveID Not In (16,33)

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		CLAIMS - Closed And Where the last action was ZI
		*******************************************************************/
		Set @log_message = 'CLAIMS - Closed And Where the last action was ZI'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			FML.STDClaimID,
			'ZJ',
			RSN.ZJCode,
			FML.ConfirmedRTWDate,
			FML.EmployeeID ,
			FML.FirstName,
			FML.LastName
		From #STDClaims CL
		Inner Join #FMLEvents FML
			On	CL.FMLEventID=FML.EventID
		Inner Join carNYLifeReasonCodes RSN
			On	FML.ReasonForLeaveDescription = RSN.Description
		Inner Join (Select
						KeyField1 As ClaimId,
						Field6 As ActionType,
						ROW_NUMBER() Over (Partition By KeyField1 Order By Cast (Stuff (Stuff(Field8, 3, 0, '-'),6,0,'-') As Datetime) Desc, mapArchiveBeginQueueID Desc, Case When Field6 = 'ZI' Then 0 Else 1 End) As "ActionOrder"
					From history_cra_stdfml_generic
					Where	mapJobID = @map_job_id
						And mapRecordType = 'D'
						And mapErrorCode Is Null
						And mapActionCode In ('N','C')) ACT
			On	ACT.ClaimID=CL.ClaimID
		Where	FML.ConfirmedRTWDate Is Not Null
			And CL.OCICurrentStatus='Closed'
			And ACT.ActionOrder=1
			And ACT.ActionType='ZI'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		CLAIMS - Closed And Where the last action was ZG
		*******************************************************************/
		Set @log_message = 'CLAIMS - Closed And Where the last action was ZG'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			CL.ClaimID,
			'ZH',
			'01',
			FML.ConfirmedRTWDate ,
			CL.EmployeeID,
			FML.FirstName,
			FML.LastName
		From #STDClaims CL
		Inner Join #FMLEvents FML
			On	CL.FMLEventID = FML.EventID
		Inner Join (Select ClaimOrEventID, ActionType,BeginDate, ROW_NUMBER() Over (Partition By ClaimOrEventID Order By BeginDate Desc) As "ActionOrder" From #Actions) ACT
			On	ACT.ClaimOrEventID=CL.ClaimID
		Left Join #Components Comp
			On	CL.ClaimId=Comp.ClaimID And Comp.ComponentCode='RBB'
		Where	ACT.ActionOrder=1
			And ACT.ActionType='ZG'
--			And (	(CL.MaternityClaim=0 And FML.ConfirmedRTWDate Is Not Null)
--				 or (Comp.ClaimID Is Not Null And FML.EventID Is Not Null And CL.MaternityClaim=0 And FML.RTWDate Is Not Null))
			And (	(FML.ConfirmedRTWDate Is Not Null)
				 or (Comp.ClaimID Is Not Null And FML.EventID Is Not Null And FML.RTWDate Is Not Null))

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		FML - Closed FML Actions which are Paid For a period of Time And now closed
		*******************************************************************/
		Set @log_message = 'FML - Closed FML Actions which are Paid For a period of Time And now closed'

		Insert Into #Actions (
			ClaimOrEventID,
			ActionType,
			ReasonForAction,
			BeginDate,
			EmployeeID,
			FirstName,
			LastName)
		Select Distinct
			FML.EventID,
			'ZH',
			RSN.ZHCode,
			IsNull (FML.ConfirmedRTWDate,DateAdd(WEEK,1,FML.EventStartDate)),
			FML.EmployeeID,
			FML.FirstName,
			FML.LastName
		From #FMLEvents FML
--		Inner Join (Select ClaimOrEventID, ActionType,BeginDate, ROW_NUMBER() Over (Partition By ClaimOrEventID Order By BeginDate Desc) As "ActionOrder" From #Actions) ACT
		Inner Join (Select ClaimOrEventID, ActionType,BeginDate, ROW_NUMBER() Over (Partition By ClaimOrEventID Order By BeginDate Desc) As "ActionOrder" From #Actions Where ActionType <> 'ZJ') ACT
			On	ACT.ClaimOrEventID = FML.EventID
		Inner Join CARNYLifeReasonCodes RSN
			On	FML.ReasonForLeaveDescription = RSN.DescriptiOn
			And RSN.ZHCode Is NOT Null
		Where	ACT.ActionOrder=1
			And ACT.ActionType='ZG'
/*
			And (	(FML.ConfirmedRTWDate Is Not Null and FML.ReasonForLeaveDescription Not In ('NEWBORN/PATERNITY'))
				 or (FML.ConfirmedRTWDate Is Null And FML.ReasonForLeaveDescription In ('NEWBORN/PATERNITY'))
				 or (FML.ConfirmedRTWDate Is Not Null And FML.ReasonForLeaveDescription In ('NEWBORN/PATERNITY') And DateDiff (dd,FML.ConfirmedRTWDate,FML.EventStartDate) < 7))
*/
			And FML.ConfirmedRTWDate Is Not Null
			And FML.CurrentStatus = 'Approved'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Header Insert
		*******************************************************************/
		Set @log_message = 'Create Header'

		Insert Into out_cra_stdfml_generic (
			mapDataChangeDate,
			mapJobID,
			mapQueueID,
			mapClientID,
			mapRecordType,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2,
			Field3,
			Field4)
		Select
			@run_Date,
			@map_job_id,
			@map_queue_id,
			@map_client_id,
			'H',
			'H',														-- KeyField1
			'H',														-- KeyField2
			'H',														-- KeyField3
			'H',														-- Field1
			Replace(Convert(VarChar(20),@run_Date,101),'/',''),			-- Field2
			'UNUM',														-- Field3
			Null														-- Field4

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		Detail Insert
		*******************************************************************/
		Set @log_message = 'Detail Insert'

		Insert Into out_cra_stdfml_generic (
			mapDataChangeDate,
			mapJobID,
			mapQueueID,
			mapClientID,
			mapRecordType,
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
			Field20)
		Select Distinct
			@run_Date,
			@map_job_id,
			@map_queue_id,
			@map_client_id,
			'D',
			ACT.ClaimOrEventID,											-- KeyField1
			ACT.ActionType,												-- KeyField2
			RIGHT('00' + ACT.ReasonForAction,2),						-- KeyField3
			'D',														-- Field1
			'000000000',												-- Field2
			ACT.EmployeeID,												-- Field3
			ACT.LastName,												-- Field4
			ACT.FirstName,												-- Field5
			ACT.ActionType,												-- Field6
			RIGHT('00' + ACT.ReasonForAction,2),						-- Field7
			Max (Replace (Convert (VarChar(20),	Case
													When ACT.ActionType = 'ZI' And DatePart (dw,ACT.BeginDate) = 7 Then dateadd (dd,2,ACT.BeginDate)
													When ACT.ActionType = 'ZI' And DatePart (dw,ACT.BeginDate) = 1 Then dateadd (dd,1,ACT.BeginDate)
													Else ACT.BeginDate
												End,101),'/','')),		-- Field8
			'12319999',													-- Field9
			Max (ACT.BeginDate),										-- Field10
			Convert (Varchar,@run_Date,112)								-- Field20
		From #Actions ACT
		Group By
			ACT.ClaimOrEventID,
			ACT.ActionType,
			ACT.ReasonForActiOn,
			ACT.EmployeeID,
			ACT.LastName,
			ACT.FirstName,
			ACT.ActionType,
			RIGHT('00' + ACT.ReasonForAction,2)

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

	End Try

	Begin Catch

		Select @error_message=@sp_name + ':Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, 'Error', @error_message, 0 ,0
		RaisError(@error_message, 16, 1)

	End Catch

End

go
dba.stagetodbo
go
