Create Procedure stage.sp_DataIO_Move_FML_to_DataIO_Sutherland_FMLA
	(
	@intClientID int,
	@intJobID int,
	@intSystemID int,
	@intDirectionFlag int
	)

As Begin


/******************************************************************
Purpose : This Proc will populate all of the DataIOFML tables with FML data
From the FML tables

Tables:	

		DataIOFMLEmployee
		DataIOFMLEvent
		DataIOFMLEventSTDClaim
		DataIOFMLLeave
		DataIOFMLLeaveProtectionStatus
		DataIOFMLLeaveTreatmentDetails
		DataIOFMLRefLeaveClassification
		DataIOFMLRefLeaveProtectionType
		DataIOFMLRefProtectionStatusReason
		DataIOFMLRefReasonForLeave

		DataIOClaim
		DataIOClaimantInfo
		DataIOClaimStatus
		DataIOMember

		DataIOTCSDemo
		DataIOTCSFMLA1
		DataIOTCSFMLA2



Inputs :	mapClientID
			mapJobID
			mapSystemID
			mapDirectionFlag

Returns : None

Authors : Sean Macklin 07-Apr-2021

History:

Notes:

*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(2000)
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)
	Declare @varDWGroupID varchar(20)
	Declare @varClientGroupID varchar(20)
	Declare @intJobRunLogID int
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime

	/*

	Declare @intJobID int
	Declare @intClientID int
	Declare @intSystemID int
	Declare @intDirectionFlag int

	Set @intJobID = 1450
	Set @intClientID = 7001
	Set @intSystemID = 7
	Set @intDirectionFlag = 0

	*/


	Set @varSPName = OBJECT_NAME(@@PROCID)

	Begin Try

		/******************************************************************
		Set Run Date
		*******************************************************************/
		Set @varLogMsg = 'Set Run Date'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'JobRunDate',
								@vcRegValue OUTPUT

		If (@vcRegValue IS Null OR ISDATE(@vcRegValue) = 0)
		Begin
			Set @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)
		End
		Else
		Begin
			Set @dteRunDate = CONVERT(datetime, @vcRegValue)
		End

		Set @vcRegValue = Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@dteRunDate As VarChar(11))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Get JobRunLogID
		*******************************************************************/
		Set @varLogMsg = 'Get JobRunLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT

		Set @intJobRunLogID = @vcRegValue

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intJobRunLogID As VarChar(11))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Move FML data Into the DataIOFMLEmployee table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEmployee table'

		Insert Into DataIOFMLEmployee (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			PartyID,
			EmployerPartyId,
			Prefix,
			Suffix,
			LastName,
			FirstName,
			MiddleName,
			GEnder,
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
			HomeEmail,
			CreateDate,
			UpdateDate)
		Select Distinct
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
			IND.PartyID,
			IND.EmployerPartyId,
			IND.Prefix,
			IND.Suffix,
			IND.LastName,
			IND.FirstName,
			IND.MiddleName,
			IND.GEnder,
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
			IND.HomeEmail,
			IND.CreateDate,
			IND.UpdateDate
		From FMLEmployeeIndividual IND
		Left Join FMLEmployeeTaxPayer TX
			On	IND.PartyID = TX.PartyId
			And IND.mapJobID=TX.mapJobID
			And TX.mapJobRunDate=@dteRunDate
			And IND.EmployerPartyId=TX.EmployerPartyId
		Left Join FMLEmployeeEmploymentInfo EMP
			On	IND.PartyID = EMP.PartyId
			And IND.mapJobID=EMP.mapJobID
			And EMP.mapJobRunDate=@dteRunDate
			And IND.EmployerPartyId=EMP.EmployerPartyId
			And EMP.UpdateDate = (Select max (Emp2.UpdateDate)
									From FMLEmployeeEmploymentInfo EMP2
									Where IND.PartyID = EMP2.PartyId
												And IND.mapJobID=EMP2.mapJobID
												And EMP.mapJobRunDate=@dteRunDate
												And IND.EmployerPartyId=EMP2.EmployerPartyId)
		Where
			IND.mapJobID = @intJobID
			And IND.mapJobRunDate = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLEvent table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEvent table'

		Insert Into DataIOFMLEvent (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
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
			STDNotIficationDate,
			ReasonForLeaveID,
			ReasonForLeaveDetailedID,
			ServiceAgreementID,
			LeaveApproverName,
			LeaveInitiatorName,
			IntakeCompleteTimestamp,
			ShortLeaveDescription,
			LeaveDescription,
			CreateUserID,
			UpdateUserID,
			CreateDate,
			UpdateDate,
			RTWType,
			ActualDeliveryDate,
			CompleteClosedReasonCode,
			SpecialistFirstName,
			SpecialistLastName)
		Select
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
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
			EV.STDNotIficationDate,
			EV.FMLRefReasonForLeave_ID,
			EV.FMLRefReasonForLeaveDescription_ID,
			EV.ServiceAgreementID,
			EV.LeaveApproverName,
			EV.LeaveInitiatorName,
			EV.IntakeCompleteTimestamp,
			EV.ShortLeaveDescription,
			EV.LeaveDescription,
			EV.CreateUserID,
			EV.UpdateUserID,
			EV.CreateDate,
			EV.UpdateDate,
			EV.RTWType,
			EV.ActualDeliveryDate,
			EV.CompleteClosedReasonCode,
			SpecialistFirstName,
			SpecialistLastName
		From FMLEvent EV
		Where	EV.mapJobID = @intJobID
			And	EV.mapJobRunDate = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLEventSTDClaim table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEventSTDClaim table'

		Insert Into DataIOFMLEventSTDClaim (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			EventID,
			ClaimID,
			ClaimSystemCode,
			CreateDate,
			UpdateDate)
		Select
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
			EVSTD.FMLEvent_EventID,
			EVSTD.ClaimID,
			EVSTD.ClaimSystemCode,
			EVSTD.CreateDate,
			EVSTD.UpdateDate
		From FMLEventSTDClaim EVSTD
		Where	EVSTD.mapJobID = @intJobID
			And	EVSTD.mapJobRunDate = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLLeaveProtectionStatus table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEventPeriodProtectionStatus table'

		Insert Into DataIOFMLLeaveProtectionStatus (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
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
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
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
		Where	EPPS.mapJobID = @intJobID
			And	EPPS.mapJobRunDate=@dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/**************************************************************************
		Update the Leave Status based on the Protection Status
		*************************************************************************/
		Set @varLogMsg = ' Calculate the latest Protection Status '

		create table #Latest (
			EventID int,
			Period int,
			OCIStatus varchar(20),
			Priority int)

		Insert Into #Latest
		Select
			LPS.EventID AS Eventid,
			LPS.PeriodID AS Period,
			OCIStatus AS OCIStatus, 
			Row_Number() Over (Partition By LPS.EventID, LPS.PeriodID Order By Priority) As Priority
		From DataIOFMLLeaveProtectionStatus LPS
		Inner Join FMLOCIRefLeaveStatus REF
			On	REF.FMLLeaveProtectionStatusID = LPS.ProtectionStatusID
		Where LPS.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		create index ix_Latest on #Latest (EventID, Period)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLLeave table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLLeave table'

		Insert Into DataIOFMLLeave (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			PeriodID,
			PhaseID,
			ClassIficationID,
			WorkScheduleID,
			EventID,
			BeginDate,
			EndDate,
			RequestDate,
			PeriodTypeCode,
			PeriodType,
			CancelledIndicatorCode,
			HoursPerWeekScheduledOffQuantity,
			CreateDate,
			UpdateDate,
			CurrentStatus)
		Select
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
			EP.PeriodID,
			EP.PhaseID,
			EP.FMLRefLeavePeriodClassIfication_ClassIficationID,
			EP.WorkScheduleID,
			EP.FMLEvent_EventID,
			EP.BeginDate,
			EP.EndDate,
			EP.RequestDate,
			EP.PeriodTypeCode,
			EP.PeriodType,
			EP.CancelledIndicatorCode,
			EP.HoursPerWeekScheduledOffQuantity,
			EP.CreateDate,
			EP.UpdateDate,
			ISNull(#Latest.OCIStatus,'Pending')
		From FMLEventLeavePeriod EP
		Left Join #Latest
			On	#Latest.Priority=1
			And #Latest.EventId=EP.FMLEvent_EventID
			And #Latest.PERIOD=EP.PeriodId
		Where	EP.mapJobID = @intJobID
			And	EP.mapJobRunDate = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLLeaveTreatmentDetails table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLLeaveTreatmentDetails table'

		Insert Into DataIOFMLLeaveTreatmentDetails (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			EmployerPartyID,
			EventID,
			PeriodId,
			LeaveCertIficationID,
			LeaveDocumentationID,
			ReceivedDate,
			LeaveCertIficationBeginDate,
			LeaveCertIficationEndDate,
			CertIficationPeriodTypeCode,
			EpisodeSchedule,
			TreatmentSchedule)
		Select Distinct
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
			EmployerPartyID,
			EventID,
			PeriodId,
			LeaveCertIficationID,
			LeaveDocumentationID,
			ReceivedDate,
			LeaveCertIficationBeginDate,
			LeaveCertIficationEndDate,
			CertIficationPeriodTypeCode,
			EpisodeSchedule,
			TreatmentSchedule
		From FMLLeaveTreatmentDetails TD
		Where	TD.mapJobID = @intJobID
			And Convert(VarChar,TD.mapJobRunDate,112) = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLRefLeavePeriodClassIfication table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLRefLeaveClassIfication table'

		Insert Into DataIOFMLRefLeaveClassIfication (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClassIficationID,
			ShortDescription,
			LongDescription,
			FMLACoverageIndicatorCode,
			OtherCoverageIndicatorCode,
			STDCoverageIndicatorCode,
			StatusProtectionsIndicatorCode,
			WorkersCompensationIndicatorCode,
			MaintainedByMethodCode,
			ActiveIndicatorCode,
			CreateRecordUserId,
			UpdateRecordUserId,
			CreateDate,
			UpdateDate)
		Select
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
			REFCLS.ClassIficationID,
			REFCLS.ShortDescription,
			REFCLS.LongDescription,
			REFCLS.FMLACoverageIndicatorCode,
			REFCLS.OtherCoverageIndicatorCode,
			REFCLS.STDCoverageIndicatorCode,
			REFCLS.StatusProtectionsIndicatorCode,
			REFCLS.WorkersCompensationIndicatorCode,
			REFCLS.MaintainedByMethodCode,
			REFCLS.ActiveIndicatorCode,
			REFCLS.CreateRecordUserId,
			REFCLS.UpdateRecordUserId,
			REFCLS.CreateDate,
			REFCLS.UpdateDate
		From FMLRefLeavePeriodClassIfication REFCLS
		Where	REFCLS.mapJobID = @intJobID
			And	REFCLS.mapJobRunDate=@dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLRefLeaveProtectionType table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLRefLeaveProtectionType table'

		Insert Into DataIOFMLRefLeaveProtectionType (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			mapDataChangeDate,
			ProtectionTypeID,
			PartyId,
			SituationId,
			FMLAConcurrentIndicatorCode,
			SecondaryJurisdictionCode,
			EntitlementModeCode,
			FrequencyModeCode,
			ProtectionJurisdictionTypeCode,
			EntitlementDaysQuantity,
			ProtectionEntitlementFrequencyQuantity,
			ShortDescription,
			LongDescription,
			Comment,
			ActiveIndicatorCode,
			CreateRecordUserId,
			UpdateRecordUserId,
			CreateDate,
			UpdateDate)
		Select Distinct
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
			PT.mapJobRunDate,
			PT.ProtectionTypeID,
			PT.PartyId,
			PT.SituationId,
			PT.FMLAConcurrentIndicatorCode,
			PT.SecondaryJurisdictionCode,
			PT.EntitlementModeCode,
			PT.FrequencyModeCode,
			PT.ProtectionJurisdictionTypeCode,
			PT.EntitlementDaysQuantity,
			PT.ProtectionEntitlementFrequencyQuantity,
			PT.ShortDescription,
			PT.LongDescription,
			PT.Comment,
			PT.ActiveIndicatorCode,
			PT.CreateRecordUserId,
			PT.UpdateRecordUserId,
			PT.CreateDate,
			PT.UpdateDate
		From FMLRefLeavePeriodProtectionType PT
		Where	PT.mapJobID = @intJobID
			And Convert(VarChar,PT.mapJobRunDate,112) = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLRefProtectionStatusReason table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLRefProtectionStatusReason table'

		Insert Into	DataIOFMLRefProtectionStatusReason (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ID,
			StatusID,
			ShortDescription,
			LongDescription,
			CreateDate,
			UpdateDate)
		Select
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
			REFPS.ID,
			REFPS.StatusID,
			REFPS.ShortDescription,
			REFPS.LongDescription,
			REFPS.CreateDate,
			REFPS.UpdateDate
		From FMLRefProtectionStatusReason REFPS
		Where	REFPS.mapJobID = @intJobID
			And	REFPS.mapJobRunDate=@dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLRefReasonForLeave table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLRefReasonForLeave table'

		Insert Into DataIOFMLRefReasonForLeave (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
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
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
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
		Where	REFRL.mapJobID = @intJobID
			And	REFRL.mapJobRunDate=@dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLPolicyHolderReportGroup table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLPolicyHolderReportGroup table'

		Insert Into DataIOFMLPolicyHolderReportGroup (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			mapDataChangeDate,
			EmployeePartyID,
			ReportGroupId,
			BeginDate,
			EndDate,
			LongName,
			ShortName,
			CreateDate,
			UpdateDate,
			EmployerPartyID)
		Select Distinct
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
			RG.mapJobRunDate,
			RG.PartyID,
			RG.ReportGroupId,
			RG.BeginDate,
			RG.EndDate,
			RG.LongName,
			RG.ShortName,
			RG.CreateDate,
			RG.UpdateDate,
			RG.EmployerPartyID
		From FMLPolicyHolderReportGroup RG
		Where	RG.mapJobID = @intJobID
			And Convert(VarChar,RG.mapJobRunDate,112) = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		 Move BAS data Into the DataIOClaim table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data Into the DataIOClaim table'

		Insert Into	DataIOClaim (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			ClaimID,
			BeginRowDate,
			EndRowDate,
			RowCreateDate,
			UserCreateID,
			UserUpdateID,
			ClaimantCustomerID,
			UserID,
			AdminAreaCode,
			UserGroupID,
			ClaimReceiveDate,
			EmployeeFormReceiveCode,
			EmployerFormReceiveCode,
			MedicalInformationReceiveCode,
			ClaimSourceSystemCode,
			SourceSystemClaimID,
			UPCEmployeePolicyCode,
			ClaimLitigation,
			ClaimEditCode,
			LastPaymentEndDate,
			ClaimFileLocationCode,
			ClaimConversionDate,
			LeadDayQuantity,
			RecurrentClaimFICAComponentCode,
			ClaimPhaseCode,
			CashFlowPlusIndicatorCode,
			BuyoutIndicatorCode,
			TakeoverClaimIndicatorCode,
			ClaimInformationCompleteDate,
			ClaimTypeCode,
			ClaimPaymentFrequencyCode,
			LifeClaimedAmount,
			ADDClaimantAmount,
			GroupUniversalLifeIndicatorCode,
			ReinsuranceIndicatorCode,
			ExtractDate,
			NavilinkIndicatorCode,
			InsuringEntityCode,
			CCPPlatformIndicatorCode)
		Select Distinct
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			Null,									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			C.ClaimantCustomerID,					-- SubscriberID
			C.ClaimantCustomerID,					-- MemberID
			C.ClaimID,							 	-- ClaimID
			C.BeginRowDate,						 	-- BeginRowDate
			C.EndRowDate,						 	-- EndRowDate
			C.RowCreateDate,					 	-- RowCreateDate
			C.UserCreateID,						 	-- UserCreateID
			C.UserUpdateID,						 	-- UserUpdateID
			C.ClaimantCustomerID,				 	-- ClaimantCustomerID
			C.UserID,							 	-- UserID
			C.AdminAreaCode,					 	-- AdminAreaCode
			C.UserGroupID,						 	-- UserGroupID
			C.ClaimReceiveDate,					 	-- ClaimReceiveDate
			C.EmployeeFormReceiveCode,			 	-- EmployeeFormReceiveCode
			C.EmployerFormReceiveCode,			 	-- EmployerFormReceiveCode
			C.MedicalInformationReceiveCode,	 	-- MedicalInformationReceiveCode
			C.ClaimSourceSystemCode,			 	-- ClaimSourceSystemCode
			C.SourceSystemClaimID,				 	-- SourceSystemClaimID
			C.UPCEmployeePolicyCode,			 	-- UPCEmployeePolicyCode
			C.ClaimLitigatiOn,					 	-- ClaimLitigation
			C.ClaimEditCode,					 	-- ClaimEditCode
			C.LastPaymentEndDate,				 	-- LastPaymentEndDate
			C.ClaimFileLocationCode,			 	-- ClaimFileLocationCode
			C.ClaimConversionDate,				 	-- ClaimConversionDate
			C.LeadDayQuantity,					 	-- LeadDayQuantity
			C.RecurrentClaimFICAComponentCode,	 	-- RecurrentClaimFICAComponentCode
			C.ClaimPhaseCode,					 	-- ClaimPhaseCode
			C.CashFlowPlusIndicatorCode,		 	-- CashFlowPlusIndicatorCode
			C.BuyoutIndicatorCode,				 	-- BuyoutIndicatorCode
			C.TakeoverClaimIndicatorCode,		 	-- TakeoverClaimIndicatorCode
			C.ClaimInformationCompleteDate,		 	-- ClaimInformationCompleteDate
			C.ClaimTypeCode,					 	-- ClaimTypeCode
			C.ClaimPaymentFrequencyCode,		 	-- ClaimPaymentFrequencyCode
			C.LifeClaimedAmount,				 	-- LifeClaimedAmount
			C.ADDClaimantAmount,				 	-- ADDClaimantAmount
			C.GroupUniversalLifeIndicatorCode,	 	-- GroupUniversalLifeIndicatorCode
			C.ReinsuranceIndicatorCode,			 	-- ReinsuranceIndicatorCode
			C.ExtractDate,						 	-- ExtractDate
			C.NavilinkIndicatorCode,			 	-- NavilinkIndicatorCode
			C.InsuringEntityCode,				 	-- InsuringEntityCode
			C.CCPPlatformIndicatorCode				-- CCPPlatformIndicatorCode
		From basClaim C
		Where	C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		 Move BAS data into the DataIOClaimantInfo table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data into the DataIOClaimantInfo table'

		Insert Into DataIOClaimantInfo (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			ClaimID,
			BeginRowDate,
			EndRowDate,
			UserCreateID,
			ClaimantCustomerID,
			ClaimantInsuredRelationshipTypeCode,
			DisabilityEventCode,
			OccupationRelatedCode,
			PrimaryDiagnosisCode,
			SecondaryDiagnosisCode,
			DisabilityBeginDate,
			ClaimResolutionExpectedDate,
			FirstTreatmentDate,
			FirstHospitalizationBeginDate,
			ActualMaternityDeliveryDate,
			DisabilityCertifyEndDate,
			BASOccupationCode,
			JobTitleText,
			WorkLevelCode,
			ParttimeRTWDate,
			LastWorkDate,
			FulltimeRTWDate,
			LossDate,
			EventCauseCode,
			CatastrophicEventCode,
			StudentIndicatorCode,
			HandicappedIndicatorCode,
			ExtractDate)
		Select Distinct
			@intJobID,									--[mapJobID]
			@intJobRunLogID,							--[mapJobRunLogID]
			@intDirectionFlag,							--[mapDirectionFlag]
			@intSystemID,								--[mapSystemID]
			@intClientID,								--[mapClientID]
			NULL,										--[mapRecordType]
			NULL,										--[mapActionCode]
			NULL,										--[mapErrorCode]
			NULL,										--[ClientGroupID]
			NULL,										--[ClientKey]
			C.ClaimantCustomerID,						--[SubscriberID]
			C.ClaimantCustomerID,						--[MemberID]
			C.ClaimID,									--[ClaimID]
			C.BeginRowDate,								--[BeginRowDate]
			C.EndRowDate,								--[EndRowDate]
			C.UserCreateID,								--[UserCreateID]
			C.ClaimantCustomerID,						--[ClaimantCustomerID]
			C.ClaimantInsuredRelationshipTypeCode,		--[ClaimantInsuredRelationshipTypeCode]
			C.DisabilityEventCode,						--[DisabilityEventCode]
			C.OccupationRelatedCode,					--[OccupationRelatedCode]
			C.PrimaryDiagnosisCode,						--[PrimaryDiagnosisCode]
			C.SecondaryDiagnosisCode,					--[SecondaryDiagnosisCode]
			C.DisabilityBeginDate,						--[DisabilityBeginDate]
			C.ClaimResolutionExpectedDate,				--[ClaimResolutionExpectedDate]
			C.FirstTreatmentDate,						--[FirstTreatmentDate]
			C.FirstHospitalizationBeginDate,			--[FirstHospitalizationBeginDate]
			C.ActualMaternityDeliveryDate,				--[ActualMaternityDeliveryDate]
			C.DisabilityCertifyEndDate,					--[DisabilityCertifyEndDate]
			C.BASOccupationCode,						--[BASOccupationCode]
			C.JobTitleText,								--[JobTitleText]
			C.WorkLevelCode,							--[WorkLevelCode]
			C.ParttimeRTWDate,							--[ParttimeRTWDate]
			C.LastWorkDate,								--[LastWorkDate]
			C.FulltimeRTWDate,							--[FulltimeRTWDate]
			C.LossDate,									--[LossDate]
			C.EventCauseCode,							--[EventCauseCode]
			C.CatastrophicEventCode,					--[CatastrophicEventCode]
			C.StudentIndicatorCode,						--[StudentIndicatorCode]
			C.HandicappedIndicatorCode,					--[HandicappedIndicatorCode]
			C.ExtractDate								--[ExtractDate]
		From basClaimantInfo C
		Where	C.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		 Move BAS data into the DataIOClaimStatus table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data into the DataIOClaimStatus table'

		Insert Into DataIOClaimStatus (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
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
			@intJobID,								--[mapJobID]
			@intJobRunLogID,						--[mapJobRunLogID]
			@intDirectionFlag,						--[mapDirectionFlag]
			@intSystemID,							--[mapSystemID]
			@intClientID,							--[mapClientID]
			NULL,									--[mapRecordType]
			NULL,									--[mapActionCode]
			NULL,									--[mapErrorCode]
			NULL,									--[ClientGroupID]
			NULL,									--[ClientKey]
			CL.ClaimantCustomerID,					--[SubscriberID]
			CL.ClaimantCustomerID,					--[MemberID]	
			C.ClaimID,								--[ClaimID]
			C.BeginRowDate,							--[BeginRowDate]
			C.EndRowDate,							--[EndRowDate]
			C.RowCreateDate,						--[RowCreateDate]
			C.UserCreateID,							--[UserCreateID]
			C.UserUpdateID,							--[UserUpdateID]
			C.UserGroupID,							--[UserGroupID]
			C.ClaimStatusEventCode,					--[ClaimStatusEventCode]
			C.ClaimStatusTypeCode,					--[ClaimStatusTypeCode]
			C.ClaimStatusReasonCode,				--[ClaimStatusReasonCode]
			C.ClaimStatusEffectiveDate,				--[ClaimStatusEffectiveDate]
			C.ExtractDate							--[ExtractDate]
		From basClaimStatus C
		Inner Join basClaim CL
			On CL.mapJobId = C.mapJobId
			And C.ClaimId = Cl.ClaimId
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		 Move BAS data Into the DataIOMember table
		*************************************************************************/
		Set @varLogMsg = 'Move BAS data Into the DataIOMember table'
	
		Insert Into	DataIOMember (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ClientGroupID,
			ClientKey,
			SubscriberID,
			MemberID,
			MemberGUID,
			TestFlag,
			RelationCode,
			SSN,
			DependentOrder,
			BeneficiaryCode,
			VerificationFlag,
			VerificationEffectiveDate,
			EmploymentStatusCode,
			EmploymentStatusEffectiveDate,
			MemberStatusCode,
			MemberStatusEffectiveDate,
			ClassCode,
			ClassEffectiveDate,
			LocationCode,
			LocationEffectiveDate,
			DepartmentCode,
			DepartmentEffectiveDate,
			JobTitleCode,
			JobTitleEffectiveDate,
			OccupationCode,
			HoursWorkedPerWeek,
			PayCycleCode,
			PayStatusCode,
			PayCheckFreq,
			BirthDate,
			BirthState,
			HireDate,
			RehireDate,
			AdjustedHireDate,
			TerminationDate,
			RetirementDate,
			LOABeginDate,
			LOAEndDate,
			LOAStatusCode,
			LOAPayStatusCode,
			LTDBeginDate,
			LTDEndDate,
			DeathDate,
			DisabledFlag,
			LoginUserName,
			LoginPassword,
			GenderCode,
			MaritalStatusCode,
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
			County,
			Country,
			AddressEffectiveDate,
			OverrideEligibilityFlag,
			OverrideZip,
			OverrideState,
			HomePhone,
			CellPhone,
			WorkPhone,
			WorkPhoneExt,
			Fax,
			Email)
		Select Distinct
			@intJobID,								-- mapJobID
			@intJobRunLogID,						-- mapJobRunLogID
			@intDirectionFlag,						-- mapDirectionFlag
			@intSystemID,							-- mapSystemID
			@intClientID,							-- mapClientID
			'ME',									-- mapRecordType
			Null,									-- mapActionCode
			Null,									-- mapErrorCode
			Null,									-- ClientGroupID
			Null,									-- ClientKey
			Individual.CustomerID,					-- SubscriberID
			Individual.CustomerID,					-- MemberID
			Null,									-- MemberGUID
			0,										-- TestFlag
			'E',									-- RelationCode
			TaxPayer.TaxPayerID,					-- SSN
			Null,									-- DependentOrder
			Null,									-- BeneficiaryCode
			Null,									-- VerificationFlag
			Null,									-- VerificationEffectiveDate
			Null,									-- EmploymentStatusCode
			Null,									-- EmploymentStatusEffectiveDate
			Null,									-- MemberStatusCode
			Null,									-- MemberStatusEffectiveDate
			Null,									-- ClassCode
			Null,									-- ClassEffectiveDate
			Null,									-- LocationCode
			Null,									-- LocationEffectiveDate
			Null,									-- DepartmentCode
			Null,									-- DepartmentEffectiveDate
			Null,									-- JobTitleCode
			Null,									-- JobTitleEffectiveDate
			Null,									-- OccupationCode
			Null,									-- HoursWorkedPerWeek
			Null,									-- PayCycleCode
			Null,									-- PayStatusCode
			Null,									-- PayCheckFreq
			Individual.BirthDate,					-- BirthDate
			Null,									-- BirthState
			Null,									-- HireDate
			Null,									-- RehireDate
			Null,									-- AdjustedHireDate
			Null,									-- TerminationDate			
			Null,									-- RetirementDate			
			Null,									-- LOABeginDate
			Null,									-- LOAEndDate
			Null,									-- LOAStatusCode
			Null,									-- LOAPayStatusCode
			Null,									-- LTDBeginDate
			Null,									-- LTDEndDate
			Individual.DeathDate,					-- DeathDate			
			Null,									-- DisabledFlag
			Null,									-- LoginUserName
			Null,									-- LoginPassword
			Individual.GenderCode,					-- GenderCode
			Null,									-- MaritalStatusCode
			IName.PrefixCode,						-- NamePrefix
			IName.FirstName,						-- NameFirst
			IName.MiddleName,						-- NameMiddle
			IName.LastName,							-- NameLast
			IName.SuffixText,						-- NameSuffix
			IAddress.FirstLineAddress,				-- Address1
			IAddress.SecondLineAddress,				-- Address2
			IAddress.CityName,						-- City
			IAddress.SecondaryJurisdictionCode,		-- State
			IAddress.PostalCode,					-- Zip
			IAddress.CountyCode,					-- County
			Null,									-- Country
			Null,									-- AddressEffectiveDate
			Null,									-- OverrideEligibilityFlag
			Null,									-- OverrideZip
			Null,									-- OverrideState
			Null,									-- HomePhone
			Null,									-- CellPhone
			Null,									-- WorkPhone
			Null,									-- WorkPhoneExt
			Null,									-- Fax
			Null									-- Email
		From basIndividual Individual
		Inner Join basTaxPayerID TaxPayer
			On	TaxPayer.mapJobID = @intJobID
			And	Individual.CustomerID = TaxPayer.CustomerID		
		Inner Join basIndividualName IName
			On	IName.mapJobID = @intJobID
			And	Individual.CustomerID = IName.CustomerID
			And IName.BeginRowDate = (Select Max (N2.BeginRowDate) From basIndividualName N2 Where N2.CustomerID = IName.CustomerID)
		Left Join basIndividualAddress IAddress
			On	IAddress.mapJobID = @intJobID
			And	Individual.CustomerID = IAddress.CustomerID		
			And IAddress.LocationStatusCode = 'PMN'
		Where	Individual.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Update M
			Set	Address1 = IAddress.FirstLineAddress,
				Address2 = IAddress.SecondLineAddress,
				City = IAddress.CityName,
				State = IAddress.SecondaryJurisdictionCode,
				Zip = IAddress.PostalCode,
				County = IAddress.CountyCode
		From DataIOMember M
		Inner Join basIndividualAddress IAddress
			On	M.mapJobID = IAddress.mapJobID
			And M.MemberID = IAddress.CustomerID
		Where	M.mapJobID = @intJobID
			And IAddress.LocationStatusCode = 'TMP'
			And IAddress.BeginDate Is Not Null
			And (   (IAddress.EndDate Is Null)
				 or (IsNull(IAddress.EndDate, '1900-01-01') = @dteRunDate))	

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/******************************************************************
		  Build Temp table #t to hold EmployeeID
		  based on the latest TaxpayerID 
		*******************************************************************/
		Set @varLogMsg = 'Build Temp table #t to hold EmployeeID'

		Select
			EmployeeID
		Into #t
		From (Select
					*,
					Row_Number() Over (Partition By TaxpayerID Order By LoadRecordCreateTimestamp Desc) as RN 
				From tcsIndividualInfo 
				Where mapjobid = @intJobID) I 
		Where I.RN = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


		/*************************************************************************
			 Move TCS data into the DataIOTCSDemo table
		*************************************************************************/
		Set @varLogMsg = 'Move TCS data into the DataIOTCSDemo table'

		Insert Into DataIOTCSDemo (
			mapJobID, 
			mapJobRunLogID, 
			mapDirectionFlag, 
			mapSystemID, 
			mapClientID, 
			mapRecordType, 
			mapActionCode, 
			mapErrorCode, 
			RecordType,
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
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			NULL,
			NULL,
			NULL,
			'02',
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
		Inner Join #t t
			On	T.EmployeeID = I.EmployeeID
		Where I.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
			 Move TCS data into the DataIOTCSFMLA1 table
		*************************************************************************/
		Set @varLogMsg = 'Move TCS data into the DataIOTCSFMLA1 table'

		Insert Into DataIOTCSFMLA1 (
			mapJobID, 
			mapJobRunLogID, 
			mapDirectionFlag, 
			mapSystemID, 
			mapClientID, 
			mapRecordType, 
			mapActionCode, 
			mapErrorCode, 
			RecordType, 
			CustomerNumber, 
			EmployeeID, 
			EmployeeWorkMailStreetAddress1, 
			EmployeeWorkMailStreetAddress2)
		Select Distinct
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			NULL,
			NULL,
			NULL,
			'05',
			FI.CustomerNumber, 
			FI.EmployeeID, 
			FI.WorkFirstLineAddress, 
			FI.WorkSecondLineAddress
		From tcsFMLAIndividual FI
		Inner Join #t t
			On	T.EmployeeID = FI.EmployeeID
		Where FI.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
			 Update Manager Email
	 
			 AccessTypeCode -> 
	 			BE = Business Email Addr
	 			HE = Home Email,
	 			BP = Business Phone,
	 			HP = Home Phone
		*************************************************************************/
		Set @varLogMsg = 'Update DataIOTCSFMLA1 - Employee Home Email'

		Update DIO
			Set EmployeeHomeEmail = IA.AccessDetail
		From DataIOTCSFMLA1 DIO
		Inner Join tcsFMLAIndividualAccess IA
			On	IA.mapJobID = DIO.mapJobID
			And	IA.EmployeeID = DIO.EmployeeID
		Where	DIO.mapJobID = @intJobID
			And	IA.AccessTypeCode = 'HE'
			And	IA.IndividualCode = 'E'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
			 Move TCS data into the DataIOTCSFMLA2 table
		*************************************************************************/
		SET @varLogMsg = 'Move TCS data into the DataIOTCSFMLA2 table'

		Insert Into DataIOTCSFMLA2 (
			mapJobID, 
			mapJobRunLogID, 
			mapDirectionFlag, 
			mapSystemID, 
			mapClientID, 
			mapRecordType, 
			mapActionCode, 
			mapErrorCode, 
			RecordType, 
			CustomerNumber, 
			EmployeeID, 
			HoursWorkedInPast12Months, 
			OfficeName, 
			SalaryorHourlyWageIndicator, 
			ReportingGroup, 
			EmployeeWorkMailStreetAddress3, 
			EmployeeWorkCity, 
			EmployeeWorkPostalCode,	
			WorkOnSaturday, 
			WorkOnSunday, 
			WorkOnMonday, 
			WorkOnTuesday, 
			WorkOnWednesday, 
			WorkOnThursday, 
			WorkOnFriday, 
			ManagerLastName, 
			ManagerFirstName, 
			ManagerMiddleName)
		Select Distinct
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			NULL,
			NULL,
			NULL,
			'06',
			I.CustomerNumber, 
			I.EmployeeID, 
			I.HoursWorkedLastTwelveMonthsQuantity, 
			I.OfficeName, 
			I.EarningTypeCode, 
			FI.ReportGroupID, 
			FI.WorkThirdLineAddress, 
			FI.WorkCityName, 
			FI.WorkPostalCode, 
			FW.NonWorkDaySaturdayCode, 
			FW.NonWorkDaySundayCode, 
			FW.NonWorkDayMondayCode, 
			FW.NonWorkDayTuesdayCode, 
			FW.NonWorkDayWednesdayCode, 
			FW.NonWorkDayThursdayCode, 
			FW.NonWorkDayFridayCode, 
			FSM.LastName, 
			FSM.FirstName, 
			FSM.MiddleName
		From tcsIndividualInfo I
		Left Join tcsFMLAIndividual FI
			On	I.mapJobID = FI.mapJobID
			And	I.EmployeeID = FI.EmployeeID
		Left Join tcsFMLAWorkSchedule FW
			On	I.mapJobID = FW.mapJobID
			And	I.EmployeeID = FW.EmployeeID
		Left Join tcsFMLAServiceManager FSM
			On	I.mapJobID = FSM.mapJobID
			And	I.EmployeeID = FSM.EmployeeID
		Where I.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


	End Try

	Begin Catch

	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'')

	/*************************************************************************
	Log Error And Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


	RaisError (@varMessage, 16, 1)

	End Catch

End
Go

Exec DBA.StageToDBO
Go
