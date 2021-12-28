Create Procedure stage.sp_transform_cra_stdfml_standard (
	@map_client_id Int,
	@map_job_id Int,
	@map_queue_id Int = 0,
	@debug Bit = 0)

As

/******************************************************
Procedure : sp_transf_cra_stdfml_Standard

Purpose : This SP will populate the Transform tables for STD/FML Interface types

Input parameters : @client_id,@map_job_id ,@map_queue_id,@debug

Output parameters : None

Return code : None

DepEndencies : None

Revision history :

Date Author Reference Change Description
03/01/13 G FINN QC# Initial version

*******************************************************/
Begin

	Declare @error_message VarChar(4000)
	Declare @sp_name VarChar(100)
	Declare @transform_sp_name VarChar(100)
	Declare @log_message VarChar(255)
	Declare @param_list VarChar(200)
	Declare @reg_value VarChar(200)
	Declare @run_date Date

	Set NoCount On

	Begin Try

		SELECT @sp_name = OBJECT_NAME(@@PROCID)

		/******************************************************************
		Set Run Date
		*******************************************************************/
		Set @log_message = 'Get Job Run Date: '

		Exec sp_mapGetDBRegValue @map_client_id, @map_job_id, 'JobRunDate', @reg_value Output

		If (@reg_value Is Null OR IsDate(@reg_value) = 0)
		Begin
			Set @run_date = GetDate()
		End
		Else
		Begin
			Set @run_date = Convert(date, @reg_value)
		End

		Set @reg_value = Null

		Set @log_message = @log_message + Cast(@run_date as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Create Temp Table with ClaimIDs and ClaimantCustomerIDs
		*************************************************************************/
		Set @log_message = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

		Create Table #t (
			ClaimantCustomerID Int Null,
			ClaimID Int Not Null) On [Primary]

		Insert Into #t
		Select Distinct
			IA.ClaimantCustomerID,
			IA.ClaimID
		From basIndividualAgreement IA
		Inner Join (Select	ClaimId,
							ClaimStatusEventCode,
							ClaimStatusTypeCode,
							ClaimStatusReasonCode,
							ClaimStatusEffectiveDate, 
							RowCreateDate,
							ROW_NUMBER() Over ( Partition By ClaimId Order By ClaimStatusEffectiveDate Desc, RowCreateDate Desc) As Latest
					From basClaimStatus
					Where mapJobID = @map_job_id) As CS
			On	CS.ClaimID = IA.ClaimID
			And	CS.Latest =1
		Inner Join carOCIBASClaimStatusMapping M
			On	M.BASEventCode = CS.ClaimStatusEventCode
			And M.BASTypeCode = CS.ClaimStatusTypeCode
			And M.BASReasonCode = CS.ClaimStatusReasonCode
		Inner Join mapJobBASPolicy P
			On	IA.PolicyID = P.basPolicyID
			And IA.mapJobID = P.mapJobID
		Where	IA.mapJobID = @map_job_id
			And M.OCIStatusReason Not In ('Marked Up In Error')

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Create NonClustered Index IDX_t On #t (ClaimID, ClaimantCustomerID)

		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move BAS data Into the TCS Demo table
		*************************************************************************/
		Set @log_message = 'Move BAS data Into the TCS Demo table'

		Insert Into transf_cra_stdfml_tcs_demo (
			mapJobID,
			mapJobsQueueID,
			CustomerNumber,
			EmployeeID,
			EmployeeIDType,
			EmployeeLastName,
			EmployeeFirstName,
			EmployeeMiddleName,
			StreetAddress1,
			StreetAddress2,
			StreetAddress3,
			City,
			ResidenceStateProvince,
			PostalCode,
			CountryCode,
			WorkStateProvince,
			DateofBirth,
			Gender,
			MaritalStatus,
			Occupation,
			HireDate,
			OriginalHireDate,
			EmploymentTerminationDate,
			EmploymentStatus,
			WeeklyScheduledWorkHours,
			DateofLastSalaryChange,
			AccommodatesRestrictions,
			SickPayHours,
			EmployeeTaxpayerID)
		Select Distinct
			@map_job_id,
			@map_queue_id,
			I.CustomerNumber,
			I.EmployeeID,
			I.EmployeeIdentifierTypeCode,
			I.LastName,
			I.FirstName,
			I.MiddleName,
			I.FirstLineAddress,
			I.SecondLineAddress,
			I.ThirdLineAddress,
			I.CityName,
			I.SecondaryJurisdictionCode,
			I.PostalCode,
			I.CountryCode,
			I.WorkLocationJurisdictionCode,
			I.BirthDate,
			I.GenderCode,
			I.MaritalStatusCode,
			I.JobTitleText,
			I.EmployHireDate,
			I.OriginalHireDate,
			I.EmployTerminationDate,
			I.EmployStatusCode,
			I.WorkWeekScheduledHourQuantity,
			I.LastEarningChangeDate,
			I.AccomodateRestrictionLimitCode,
			I.AccomodateSickPayHourQuantity,
			I.TaxpayerID
		From tcsIndividualInfo I
		Inner Join basTaxPayerID T
			On	I.mapJobID = T.mapJobID
			And I.TaxpayerID = Replace (T.TaxpayerID, '-', '')
		Where I.mapJobID = @map_job_id
		--This will ensure no duplicates as it takes the most recent record
		And loadrecordcreatetimestamp = (Select max(loadrecordcreatetimestamp) From tcsIndividualInfo Where mapJobID = @map_job_id And TaxpayerID=I.TaxpayerID)

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move BAS data Into the Member table
		*************************************************************************/
		Set @log_message = 'Move BAS data Into the Member table'

		Insert Into transf_cra_stdfml_member (
			mapJobID,
			mapJobsQueueID,
			SubscriberID,
			MemberID,
			TestFlag,
			RelationCode,
			SSN,
			BirthDate,
			DeathDate,
			GenderCode,
			NamePrefix,
			NameFirst,
			NameMiddle,
			NameLast,
			NameSuffix,
			Address1,
			Address2,
			City,
			State,
			Zip,
			County)
		Select Distinct
			@map_job_id,						-- mapJobID
			@map_queue_id,						-- mapJobRunLogID
			Tmp.ClaimantCustomerID,				-- SubscriberID
			Tmp.ClaimantCustomerID,				-- MemberID
			0,									-- TestFlag
			'E',								-- RelationCode
			TaxPayer.TaxPayerID,				-- SSN
			Individual.BirthDate,				-- BirthDate
			Individual.DeathDate,				-- DeathDate
			Individual.GenderCode,				-- GenderCode
			IName.PrefixCode,					-- NamePrefix
			IName.FirstName,					-- NameFirst
			IName.MiddleName,					-- NameMiddle
			IName.LastName,						-- NameLast
			IName.SuffixText,					-- NameSuffix
			IAddress.FirstLineAddress,			-- Address1
			IAddress.SecondLineAddress,			-- Address2
			IAddress.CityName,					-- City
			IAddress.SecondaryJurisdictionCode,	-- State
			IAddress.PostalCode,				-- Zip
			IAddress.CountyCode					-- County
		From #t Tmp
		Inner Join basIndividual Individual
			On Tmp.ClaimantCustomerID = Individual.CustomerID
		Inner Join basTaxPayerID TaxPayer
			On Tmp.ClaimantCustomerID = TaxPayer.CustomerID
		Inner Join basIndividualName IName
			On Tmp.ClaimantCustomerID = IName.CustomerID
		Left Join basIndividualAddress IAddress
			On Tmp.ClaimantCustomerID = IAddress.CustomerID
		Where	IAddress.LocationStatusCode = 'PMN'
			And Individual.mapJobID = @map_job_id
			And IName.mapJobID = @map_job_id
			And IAddress.mapJobID = @map_job_id
			And TaxPayer.mapJobID = @map_job_id

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move BAS data Into the Claim table
		*************************************************************************/
		Set @log_message = 'Move BAS data Into the Claim table'

		Insert Into transf_cra_stdfml_claim (
			mapJobID,
			mapJobsQueueID,
			SubscriberID,
			MemberID,
			ClaimantCustomerID,
			UserID,
			ClaimID,
			SourceSystemClaimID,
			AdminAreaCode,
			ClaimReceiveDate,
			ClaimSourceSystemCode,
			LastPaymentEndDate,
			TakeoverClaimIndicatorCode,
			ClaimInformationCompleteDate,
			ClaimTypeCode,
			ClaimPaymentFrequencyCode,
			OccupationRelatedCode,
			PrimaryDiagnosisCode,
			SecondaryDiagnosisCode,
			EliminationPeriodEndDate,
			DisabilityBeginDate,
			BenefitBeginDate,
			ClaimResolutionExpectedDate,
			DisabilityCertifyEndDate,
			JobTitleText,
			WorkLevelCode,
			ParttimeRTWDate,
			LastWorkDate,
			FulltimeRTWDate,
			EmployeeCustomerID,
			EmployeeHireDate,
			EmployeeID,
			IsApproved,
			OCICurrentStatus,
			OCIStatusReason,
			CurrentClaimStatusEventCode,
			CurrentClaimStatusTypeCode,
			CurrentClaimStatusReasonCode,
			CurrentClaimStatusEffectiveDate,
			CurrentClaimStatusRowCreateDate,
			CustomerCareSpecialistFirstName,
			CustomerCareSpecialistLastName,
			PlanEarningsAmount,
			PayGroupID)
		Select Distinct
			@map_job_id,										-- mapJobID
			@map_queue_id,										-- mapJobRunLogID
			Tmp.ClaimantCustomerID,								-- SubscriberID
			Tmp.ClaimantCustomerID,								-- MemberID
			C.ClaimantCustomerID,
			C.UserID,											-- UserID
			C.ClaimID,											-- ClaimID
			C.SourceSystemClaimID,								-- SourceSystemClaimID
			C.AdminAreaCode,									-- AdminAreaCode
			C.ClaimReceiveDate,									-- ClaimReceiveDate
			C.ClaimSourceSystemCode,							-- ClaimSourceSystemCode
			C.LastPaymentEndDate,								-- LastPaymentEndDate
			C.TakeoverClaimIndicatorCode,						-- TakeoverClaimIndicatorCode
			C.ClaimInformationCompleteDate,						-- ClaimInformationCompleteDate
			C.ClaimTypeCode,									-- ClaimTypeCode
			C.ClaimPaymentFrequencyCode,						-- ClaimPaymentFrequencyCode
			CLI.OccupationRelatedCode,							-- OccupationRelatedCode
			CLI.PrimaryDiagnosisCode,							-- PrimaryDiagnosisCode
			CLI.SecondaryDiagnosisCode,							-- SecondaryDiagnosisCode
			ISNull(STD.UserEliminationPeriodEndDate,
			STD.PlanEliminationPeriodEndDate),
			CLI.DisabilityBeginDate,							-- DisabilityBeginDate
			DATEADD(DAY,1,ISNull(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)),
			CLI.ClaimResolutionExpectedDate,					-- ClaimResolutionExpectedDate
			CLI.DisabilityCertifyEndDate,						-- DisabilityCertifyEndDate
			CLI.JobTitleText,									-- JobTitleText
			CLI.WorkLevelCode,									-- WorkLevelCode
			CLI.ParttimeRTWDate,								-- ParttimeRTWDate
			CLI.LastWorkDate,									-- LastWorkDate
			CLI.FulltimeRTWDate,								-- FulltimeRTWDate
			I.EmployeeCustomerID,								-- EmployeeCustomerID
			I.EmployeeHireDate,									-- EmployeeHireDate
			I.EmployeeID,										-- EmployeeID
			Case When (CSappr.ClaimID Is Not Null) Then 1 Else 0 End,
			M.OCICurrentStatus,
			M.OCIStatusReason,
			CurrentStatus.ClaimStatusEventCode,
			CurrentStatus.ClaimStatusTypeCode,
			CurrentStatus.ClaimStatusReasonCode,
			CurrentStatus.ClaimStatusEffectiveDate,
			CurrentStatus.RowCreateDate,
			IName.FirstName,
			IName.LastName,
			STD.PlanEarningsAmount,
			IA.PayGroupID
		From basClaim C
		Inner Join #t Tmp
			On Tmp.ClaimID = C.ClaimID
		Left Join basIndividualAgreement IA
			On	IA.ClaimID = C.ClaimID
			And IA.mapJobId = C.mapJobId
		Left Join basClaimantInfo CLI
			On	CLI.ClaimID = C.ClaimID
			And CLI.mapJobId = C.mapJobId
		Left Join basInsuredClaimInfo I
			On	I.ClaimID = C.ClaimID
			And I.mapJobId = C.mapJobId
		Left Join basSTDClaimCoverage STD
			On	STD.ClaimID = C.ClaimID
			And STD.mapJobId = C.mapJobId
		Inner Join (Select	ClaimId,
							ClaimStatusEventCode,
							ClaimStatusTypeCode,
							ClaimStatusReasonCode,
							ClaimStatusEffectiveDate, 
							RowCreateDate,ROW_NUMBER() Over (Partition By ClaimId
					Order By ClaimStatusEffectiveDate Desc, RowCreateDate Desc) As Latest
					From basClaimStatus
					Where mapJobID = @map_job_id) As CurrentStatus
			On	CurrentStatus.ClaimID = C.ClaimID
			And CurrentStatus.Latest =1
		Left Join carOCIBASClaimStatusMapping M
			On	M.BASEventCode = CurrentStatus.ClaimStatusEventCode
			And M.BASTypeCode = CurrentStatus.ClaimStatusTypeCode
			And M.BASReasonCode = CurrentStatus.ClaimStatusReasonCode
		Left Join basClaimStatus CSappr
			On	CSappr.ClaimID = C.ClaimID
			And CSappr.mapJobID = C.mapJobID
			And CSappr.ClaimStatusTypeCode='PAYINP'
		Left Join basUser U
			On	C.UserID = U.UserID
			And C.mapJobId = U.mapJobId
		Left Join basIndividualName IName
			On	U.CustomerID = IName.CustomerID
			And U.mapJobID = IName.mapJobID
		Where C.mapJobId = @map_job_id

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move BAS data Into the Claim Status table
		*************************************************************************/
		Set @log_message = 'Move BAS data Into the Claim Status table'

		Insert Into transf_cra_stdfml_claim_status (
			mapJobID,
			mapJobsQueueID,
			MemberID,
			ClaimID,
			BeginRowDate,
			EndRowDate,
			RowCreateDate,
			UserCreateID,
			UserUpdateID,
			UserGroupID,
			ClaimStatusEventCode,
			ClaimStatusTypeCode,
			ClaimStatusReasonCode,
			ClaimStatusEffectiveDate,
			ExtractDate)
		Select Distinct
			@map_job_id,
			@map_queue_id,
			Tmp.ClaimantCustomerID,
			C.ClaimID,
			C.BeginRowDate,
			C.EndRowDate,
			C.RowCreateDate,
			C.UserCreateID,
			C.UserUpdateID,
			C.UserGroupID,
			C.ClaimStatusEventCode,
			C.ClaimStatusTypeCode,
			C.ClaimStatusReasonCode,
			C.ClaimStatusEffectiveDate,
			C.ExtractDate
		From basClaimStatus C
		Inner Join #t Tmp
			On Tmp.ClaimID = C.ClaimID
		Where	C.mapJobId = @map_job_id

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message


		/*************************************************************************
		Move BAS data Into the Component Payee table
		*************************************************************************/
		Set @log_message = 'Move BAS data Into the ComponentPayee table'

		Insert Into transf_cra_stdfml_comp_payee
		(
			mapJobID,
			mapJobsQueueID,
			ClaimID,
			PaymentTypeCode,
			ComponentCode,
			BeginDate,
			SecondaryJurisdictionCode,
			PayeeCustomerID,
			PayeeInternalSequenceID,
			PayeeRecordCreateTimestamp,
			AssignorCustomerID,
			AssignorInternalSequenceID,
			BeginRowDate,
			EndRowDate,
			SecondaryJurisdictionTypeCode,
			EndDate,
			RowCreateDate,
			UserCreateID,
			UserUpdateID,
			ComponentAmount,
			ServiceTypeCode,
			AdvicetoPayServiceBenefitPercent,
			BatchProcessCode,
			PayeeCurrentStatusCode,
			DeleteDate,
			ExtractDate)
		Select Distinct
			@map_job_id,
			@map_queue_id,
			C.ClaimID,
			C.PaymentTypeCode,
			C.ComponentCode,
			C.BeginDate,
			C.SecondaryJurisdictionCode,
			C.PayeeCustomerID,
			C.PayeeInternalSequenceID,
			C.PayeeRecordCreateTimestamp,
			C.AssignorCustomerID,
			C.AssignorInternalSequenceID,
			C.BeginRowDate,
			C.EndRowDate,
			C.SecondaryJurisdictionTypeCode,
			C.EndDate,
			C.RowCreateDate,
			C.UserCreateID,
			C.UserUpdateID,
			C.ComponentAmount,
			C.ServiceTypeCode,
			C.AdvicetoPayServiceBenefitPercent,
			C.BatchProcessCode,
			C.PayeeCurrentStatusCode,
			C.DeleteDate,
			C.ExtractDate
		From basComponentPayee C
		Inner Join #t Tmp
			On Tmp.ClaimID = C.ClaimID
		Where C.mapJobId = @map_job_id

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message


		/*************************************************************************
		Move BAS data Into the Component Payee Hst table
		*************************************************************************/
		Set @log_message = 'Move BAS data Into the Component Payee History table'

		Insert Into transf_cra_stdfml_comp_payee_hst (
			mapJobID,
			mapJobsQueueID,
			ClaimID,
			PaymentTypeCode,
			ComponentCode,
			BeginDate,
			SecondaryJurisdictionCode,
			BeginRowDate,
			EndRowDate,
			HistoryRowCreateDate,
			SecondaryJurisdictionTypeCode,
			EndDate,
			RowCreateDate,
			UserCreateID,
			UserUpdateID,
			ComponentAmount,
			ServiceTypeCode,
			AdvicetoPayServiceBenefitPercent,
			PayeeCustomerID,
			PayeeInternalSequenceID,
			PayeeRecordCreateTimestamp,
			BatchProcessCode,
			AssignorCustomerID,
			AssignorInternalSequenceID,
			ExtractDate)
		Select Distinct
			@map_job_id,
			@map_queue_id,
			C.ClaimID,
			C.PaymentTypeCode,
			C.ComponentCode,
			C.BeginDate,
			C.SecondaryJurisdictionCode,
			C.BeginRowDate,
			C.EndRowDate,
			C.HistoryRowCreateDate,
			C.SecondaryJurisdictionTypeCode,
			C.EndDate,
			C.RowCreateDate,
			C.UserCreateID,
			C.UserUpdateID,
			C.ComponentAmount,
			C.ServiceTypeCode,
			C.AdvicetoPayServiceBenefitPercent,
			C.PayeeCustomerID,
			C.PayeeInternalSequenceID,
			C.PayeeRecordCreateTimestamp,
			C.BatchProcessCode,
			C.AssignorCustomerID,
			C.AssignorInternalSequenceID,
			C.ExtractDate
		From basComponentPayeeHst C
		Inner Join #t Tmp
			On Tmp.ClaimID = C.ClaimID
		Where C.mapJobId = @map_job_id

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the FML Event STD Claim table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the FML Event STD Claim table'

		Insert Into transf_cra_stdfml_event_claim (
			mapJobID,
			mapJobsQueueID,
			EventID,
			ClaimID,
			ClaimSystemCode,
			CreateDate,
			UpdateDate)
		Select Distinct
			@map_job_id,
			@map_queue_id,
			FMLEvent_EventID,
			ClaimID,
			ClaimSystemCode,
			CreateDate,
			UpdateDate
		From FMLEventSTDClaim EVSTD
		Where	EVSTD.mapJobID = @map_job_id
			And EVSTD.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the FML Event table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the FML Event table '

		Insert Into transf_cra_stdfml_event (
			mapJobID,
			mapJobsQueueID,
			EmployeePartyID,
			EventID,
			BeginDate,
			EndDate,
			ProjectedEndDate,
			RequestDate,
			LastWorkDate,
			RTWDate,
			RTWDateTypeCode,
			HoursLast12MonthsQuantity,
			OpenLeaveIndicatorCode,
			ClosedReasonCode,
			EmployerApprovedLeaveIndicatorCode,
			ChronicConditionIndicatorCode,
			SicknessAccidentIndicatorCode,
			STDNotificationDate,
			ReasonForLeaveID,
			ReasonForLeaveDetailedID,
			ServiceAgreementID,
			LeaveApproverName,
			LeaveInitiatorName,
			IntakeCompleteTimestamp,
			CreateUserID,
			UpdateUserID,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			EV.FMLEmployee_PartyID,
			EV.EventID,
			EV.BeginDate,
			EV.EndDate,
			EV.ProjectedEndDate,
			EV.RequestDate,
			EV.LastWorkDate,
			EV.RTWDate,
			EV.RTWDateTypeCode,
			EV.HoursLast12MonthsQuantity,
			EV.OpenLeaveIndicatorCode,
			EV.ClosedReasonCode,
			EV.EmployerApprovedLeaveIndicatorCode,
			EV.ChronicConditionIndicatorCode,
			EV.SicknessAccidentIndicatorCode,
			EV.STDNotificationDate,
			EV.FMLRefReasonForLeave_ID,
			EV.FMLRefReasonForLeaveDescription_ID,
			EV.ServiceAgreementID,
			EV.LeaveApproverName,
			EV.LeaveInitiatorName,
			EV.IntakeCompleteTimestamp,
			EV.CreateUserID,
			EV.UpdateUserID,
			EV.CreateDate,
			EV.UpdateDate
		From FMLEvent EV
		Where	EV.mapJobID = @map_job_id
			And	EV.mapJobRunDate=@run_date
			And IsNull (HistoricIndicatorCode,'N') <> 'Y'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the FMLLeave table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the FMLLeave table'

		Insert Into transf_cra_stdfml_leave (
			mapJobID,
			mapJobsQueueID,
			PeriodID,
			PhaseID,
			ClassificationID,
			WorkScheduleID,
			EventID,
			BeginDate,
			EndDate,
			RequestDate,
			PeriodTypeCode,
			CancelledIndicatorCode,
			HoursPerWeekScheduledOffQuantity,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			EP.PeriodID,
			EP.PhaseID,
			EP.FMLRefLeavePeriodClassification_ClassificationID,
			EP.WorkScheduleID,
			EP.FMLEvent_EventID,
			EP.BeginDate,
			EP.EndDate,
			EP.RequestDate,
			EP.PeriodTypeCode,
			EP.CancelledIndicatorCode,
			EP.HoursPerWeekScheduledOffQuantity,
			EP.CreateDate,
			EP.UpdateDate
		From FMLEventLeavePeriod EP
		Where	EP.mapJobID = @map_job_id
			And	EP.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the ProtectionEligibility table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the ProtectionEligibility table'

		Insert Into transf_cra_stdfml_protection_elig (
			mapJobID,
			mapJobsQueueID,
			EventID,
			EligibilityReasonCode,
			EligibilityReasonOtherText,
			EligibilityIndicatorCode,
			SituationID,
			ProtectionTypeID,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			EPE.FMLEvent_EventID,
			EPE.EligibilityReasonCode,
			EPE.EligibilityReasonOtherText,
			EPE.EligibilityIndicatorCode,
			EPE.SituationID,
			EPE.ProtectionTypeID,
			EPE.CreateDate,
			EPE.UpdateDate
		From FMLEventProtectionEligibility EPE
		Where	EPE.mapJobID = @map_job_id
			And	EPE.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the WorkSchedule table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the WorkSchedule table'

		Insert Into transf_cra_stdfml_work_schedule (
			mapJobID,
			mapJobsQueueID,
			WorkScheduleID,
			EventID,
			BeginDate,
			EndDate,
			AverageDaysWorkedPerWeekQuantity,
			AverageHoursWorkedPerWeekQuantity,
			MondayScheduledWorkdayIndicator,
			TuesdayScheduledWorkdayIndicator,
			WednesdayScheduledWorkdayIndicator,
			ThursdayScheduledWorkdayIndicator,
			FridayScheduledWorkdayIndicator,
			SaturdayScheduledWorkdayIndicator,
			SundayScheduledWorkdayIndicator,
			WorkScheduleVariesIndicatorCode,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			EWS.WorkScheduleID,
			EWS.FMLEvent_EventID,
			EWS.BeginDate,
			EWS.EndDate,
			EWS.AverageDaysWorkedPerWeekQuantity,
			EWS.AverageHoursWorkedPerWeekQuantity,
			EWS.MondayScheduledWorkdayIndicator,
			EWS.TuesdayScheduledWorkdayIndicator,
			EWS.WednesdayScheduledWorkdayIndicator,
			EWS.ThursdayScheduledWorkdayIndicator,
			EWS.FridayScheduledWorkdayIndicator,
			EWS.SaturdayScheduledWorkdayIndicator,
			EWS.SundayScheduledWorkdayIndicator,
			EWS.WorkScheduleVariesIndicatorCode,
			EWS.CreateDate,
			EWS.UpdateDate
		From FMLEventWorkSchedule EWS
		Where	EWS.mapJobID = @map_job_id
			And	EWS.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the ProtectionStatus table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the ProtectionStatus table'

		Insert Into transf_cra_stdfml_protection_status (
			mapJobID,
			mapJobsQueueID,
			EventID,
			PeriodID,
			ProtectionTypeID,
			ProtectionStatusID,
			ProtectionStatusDescription,
			ProtectionStatusReasonID,
			DaysProtectionAvailable,
			HoursProtectionAvailable,
			MinutesProtectionAvailable,
			WeeksProtectionAvailable,
			DaysProtectionTaken,
			HoursProtectionTaken,
			MinutesProtectionTaken,
			WeeksProtectionTaken,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			EPPS.FMLEvent_EventID,
			EPPS.FMLEventLeavePeriod_PeriodID,
			EPPS.ProtectionTypeID,
			EPPS.ProtectionStatusID,
			EPPS.ProtectionStatusDescription,
			EPPS.FLMRefProtectionStatusReason_ID,
			EPPS.DaysProtectionAvailable,
			EPPS.HoursProtectionAvailable,
			EPPS.MinutesProtectionAvailable,
			EPPS.WeeksProtectionAvailable,
			EPPS.DaysProtectionTaken,
			EPPS.HoursProtectionTaken,
			EPPS.MinutesProtectionTaken,
			EPPS.WeeksProtectionTaken,
			EPPS.CreateDate,
			EPPS.UpdateDate
		From FMLEventLeavePeriodProtectionStatus EPPS
		Where	EPPS.mapJobID = @map_job_id
			And	EPPS.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the IntermittentAbsence table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the IntermittentAbsence table'

		Insert Into transf_cra_stdfml_Int_absence (
			mapJobID,
			mapJobsQueueID,
			IntermittentAbsenceID,
			EventID,
			PeriodID,
			BeginDate,
			EndDate,
			ReportDate,
			HoursAbsentQuantity,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			EPIM.IntermittentAbsenceID,
			EPIM.FMLEvent_EventID,
			EPIM.FMLEventLeavePeriod_PeriodID,
			EPIM.BeginDate,
			EPIM.EndDate,
			EPIM.ReportDate,
			EPIM.HoursAbsentQuantity,
			EPIM.CreateDate,
			EPIM.UpdateDate
		From FMLEventLeavePeriodIntermittentAbsence EPIM
		Where	EPIM.mapJobID = @map_job_id
			And	EPIM.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the ProtectionStatusReason table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the ProtectionStatusReason table'

		Insert Into transf_cra_stdfml_protection_status_rsn (
			mapJobID,
			mapJobsQueueID,
			ID,
			StatusID,
			ShortDescription,
			LongDescription,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			REFPS.ID,
			REFPS.StatusID,
			REFPS.ShortDescription,
			REFPS.LongDescription,
			REFPS.CreateDate,
			REFPS.UpdateDate
		From FMLRefProtectionStatusReason REFPS
		Where	REFPS.mapJobID = @map_job_id
			And	REFPS.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the ReasonForLeave table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the ReasonForLeave table'

		Insert Into transf_cra_stdfml_leave_rsn (
			mapJobID,
			mapJobsQueueID,
			ID,
			CategoryID,
			CategoryDescription,
			ShortDescription,
			LongDescription,
			ReportDescription,
			LeavePhaseRequired,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			REFRL.ID,
			REFRL.CategoryID,
			REFRL.CategoryDescription,
			REFRL.ShortDescription,
			REFRL.LongDescription,
			REFRL.ReportDescription,
			REFRL.LeavePhaseRequired,
			REFRL.CreateDate,
			REFRL.UpdateDate
		From FMLRefReasonForLeave REFRL
		Where	REFRL.mapJobID = @map_job_id
			And	REFRL.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the ReasonForLeaveDetailed table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the ReasonForLeaveDetailed table'

		Insert Into transf_cra_stdfml_leave_rsn_dtl (
			mapJobID,
			mapJobsQueueID,
			ID,
			ReasonForLeaveID,
			ShortDescription,
			LongDescription,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			REFRLD.ID,
			REFRLD.FMLRefReasonForLeave_ID,
			REFRLD.ShortDescription,
			REFRLD.LongDescription,
			REFRLD.CreateDate,
			REFRLD.UpdateDate
		From FMLRefReasonForLeaveDetailed REFRLD
		Where	REFRLD.mapJobID = @map_job_id
			And	REFRLD.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the Leave Classification table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the Leave Classification table'

		Insert Into	transf_cra_stdfml_leave_class (
			mapJobID,
			mapJobsQueueID,
			ClassificationID,
			ShortDescription,
			LongDescription,
			FMLACoverageIndicatorCode,
			OtherCoverageIndicatorCode,
			STDCoverageIndicatorCode,
			StatusProtectionsIndicatorCode,
			WorkersCompensationIndicatorCode,
			MaIntainedByMethodCode,
			ActiveIndicatorCode,
			CreateRecordUserId,
			UpdateRecordUserId,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			REFCLS.ClassificationID,
			REFCLS.ShortDescription,
			REFCLS.LongDescription,
			REFCLS.FMLACoverageIndicatorCode,
			REFCLS.OtherCoverageIndicatorCode,
			REFCLS.STDCoverageIndicatorCode,
			REFCLS.StatusProtectionsIndicatorCode,
			REFCLS.WorkersCompensationIndicatorCode,
			REFCLS.MaIntainedByMethodCode,
			REFCLS.ActiveIndicatorCode,
			REFCLS.CreateRecordUserId,
			REFCLS.UpdateRecordUserId,
			REFCLS.CreateDate,
			REFCLS.UpdateDate
		From FMLRefLeavePeriodClassification REFCLS
		Where	REFCLS.mapJobID = @map_job_id
			And	REFCLS.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the FMLEmployee table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the FMLEmployee table'

		Insert Into transf_cra_stdfml_employee (
			mapJobID,
			mapJobsQueueID,
			PartyID,
			EmployerPartyId,
			Prefix,
			Suffix,
			LastName,
			FirstName,
			MiddleName,
			Gender,
			DateOfBirth,
			MaritalStatus,
			TaxPayerID,
			TaxPayerIDType,
			PartyIDLocationCode,
			EmployeeID,
			JobTitle,
			OriginalHireDate,
			HireDate,
			STDCoverageBeginDate,
			EconomicHardshipIndicatorCode,
			SpouseEmployedBySameEmployerIndicator,
			KeyEmployeeIndicator,
			ReportGroupId,
			EarningsTypeCode,
			WeekEarningsAmount,
			CreateDate,
			UpdateDate)
		Select Distinct
			@map_job_id,
			@map_queue_id,
			IND.PartyID,
			IND.EmployerPartyId,
			IND.Prefix,
			IND.Suffix,
			IND.LastName,
			IND.FirstName,
			IND.MiddleName,
			IND.Gender,
			IND.DateOfBirth,
			IND.MaritalStatus,
			TX.TaxPayerID,
			TX.TaxPayerIDType,
			EMP.PartyIDLocationCode,
			EMP.EmployeeID,
			EMP.JobTitle,
			EMP.OriginalHireDate,
			EMP.HireDate,
			EMP.STDCoverageBeginDate,
			EMP.EconomicHardshipIndicatorCode,
			EMP.SpouseEmployedBySameEmployerIndicator,
			EMP.KeyEmployeeIndicator,
			EMP.ReportGroupId,
			EMP.EarningsTypeCode,
			EMP.WeekEarningsAmount,
			IND.CreateDate,
			IND.UpdateDate
		From FMLEmployeeIndividual IND
		Left Join FMLEmployeeTaxPayer TX
			On	IND.PartyID = TX.PartyId
			And IND.mapJobID=TX.mapJobID
			And TX.mapJobRunDate=@run_date
			And IND.EmployerPartyId=TX.EmployerPartyId
		Left Join FMLEmployeeEmploymentInfo EMP
			On	IND.PartyID = EMP.PartyId
			And IND.mapJobID=EMP.mapJobID
			And EMP.mapJobRunDate=@run_date
			And IND.EmployerPartyId=EMP.EmployerPartyId
		Where	IND.mapJobID = @map_job_id
			And	IND.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/*************************************************************************
		Move FML data Into the FMLActionHistory table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the FMLActionHistory table'

		Insert Into	transf_cra_stdfml_action_hst (
			mapJobID,
			mapJobsQueueID,
			ActionID,
			LeaveActionID,
			EventID,
			PeriodID,
			MediaID,
			UserID,
			EffectiveDate,
			GeneratedMethodCode,
			CreateDate,
			UpdateDate)
		Select
			@map_job_id,
			@map_queue_id,
			ACTHST.ActionID,
			ACTHST.LeaveActionID,
			ACTHST.FMLEvent_EventID,
			ACTHST.FMLEventPeriod_PeriodID,
			ACTHST.MediaID,
			ACTHST.UserID,
			ACTHST.EffectiveDate,
			ACTHST.GeneratedMethodCode,
			ACTHST.CreateDate,
			ACTHST.UpdateDate
		From FMLActionHistory ACTHST
		Where	ACTHST.mapJobID = @map_job_id
			And	ACTHST.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/* *************************************************************************
		Move FML data Into the FMLEmployeeAddress table
		*************************************************************************/
		Set @log_message = 'Move FML data Into the FMLEmployeeAddress table'

		Insert Into transf_cra_stdfml_employee_addr (
			mapJobID,
			mapJobsQueueID,
			PartyID,
			EmployerPartyId,
			AddressSequenceID,
			RevisionID,
			AddressType,
			AddressBeginDate,
			AddressEndDate,
			AddressLine1,
			AddressLine2,
			AddressLine3,
			City,
			Country,
			PostalCode,
			SecondaryJurisdictionCode,
			SecondaryJurisdictionCodeType,
			DefaultIndicatorCode,
			CreateDate,
			UpdateDate)
		Select Distinct
			@map_job_id,
			@map_queue_id,
			AD.PartyID,
			AD.EmployerPartyId,
			AD.AddressSequenceID,
			AD.RevisionID,
			AD.AddressType,
			AD.BeginDate,
			AD.EndDate,
			AD.AddressLine1,
			AD.AddressLine2,
			AD.AddressLine3,
			AD.City,
			AD.Country,
			AD.PostalCode,
			AD.SecondaryJurisdictionCode,
			AD.SecondaryJurisdictionCodeType,
			AD.DefaultIndicatorCode,
			AD.CreateDate,
			AD.UpdateDate
		From FMLEmployeeAddress AD
		Where	AD.mapJobID = @map_job_id
			And AD.mapJobRunDate=@run_date

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/**************************************************************************
		Update the Leave Status based on the Protection Status
		*************************************************************************/
		Set @log_message = ' Update the Leave Status based on the Protection Status '

		Update transf_cra_stdfml_leave
			Set CurrentStatus = Latest.OCIStatus
		From transf_cra_stdfml_leave LV
		Inner Join (Select	LPS.EventID AS Eventid, 
							LPS.PeriodID AS Period,
							OCIStatus AS OCIStatus, 
							row_number() Over (Partition By LPS.EventID, LPS.PeriodID Order By Priority) As Priority
					From transf_cra_stdfml_protection_status LPS
					Inner Join FMLOCIRefLeaveStatus REF
						On REF.FMLLeaveProtectionStatusID = LPS.ProtectionStatusID
					Where LPS.mapJobID = @map_job_id) As Latest
			On	Latest.Priority = 1
			And Latest.EventId = LV.EventId
			And Latest.Period = LV.PeriodId
		Where LV.mapJobid=@map_job_id

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount as VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

	End Try

	Begin Catch
		-- Store the Error Message in the var
		Select @error_message=@sp_name + ':Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as VarChar)

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, 'Error', @error_message, 0 ,0

		RAISERROR(@error_message, 16, 1)
	End Catch;
End

go
dba.stagetodbo
go
