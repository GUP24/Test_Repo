Create Procedure stage.sp_DataIO_Move_FML_to_DataIO_Kelly_CertDetail_230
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

DataIOFMLActionHistory
DataIOFMLEmployee
DataIOFMLEmployeeAddress
DataIOFMLEvent
DataIOFMLEventProtectionEligibility
DataIOFMLEventSTDClaim
DataIOFMLEventWorkSchedule
DataIOFMLLeave
DataIOFMLLeaveIntermittentAbsence
DataIOFMLLeaveProtectionStatus
DataIOFMLPolicyHolderReportGroup
DataIOFMLRefLeaveClassIfication
DataIOFMLRefLeaveProtectionType
DataIOFMLRefProtectionStatusReason
DataIOFMLRefReasonForLeave
DataIOFMLRefReasonForLeaveDetailed

DataIOFMLEvent
DataIOFMLLeave
DataIOFMLLeaveTreatmentDetails
DataIOFMLEmployee
DataIOFMLRefReasonForLeave



Inputs : mapClientID
mapJobID
mapSystemID
mapDirectionFlag

Returns : None

Authors : Sean Macklin 31-Jul-2020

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
		Move FML data Into the DataIOFMLEvent table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEvent table'

		Insert Into DataIOFMLEvent_230 (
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
		From FMLEvent_230 EV
		Where	EV.mapJobID = @intJobID
			And	EV.mapJobRunDate = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLLeaveProtectionStatus table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEventPeriodProtectionStatus table'

		Insert Into DataIOFMLLeaveProtectionStatus_230 (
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
		From FMLEventLeavePeriodProtectionStatus_230 EPPS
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
		From DataIOFMLLeaveProtectionStatus_230 LPS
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

		Insert Into DataIOFMLLeave_230 (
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
		From FMLEventLeavePeriod_230 EP
		Left Join #Latest
			On	#Latest.Priority=1
			And #Latest.EventId=EP.FMLEvent_EventID
			And #Latest.PERIOD=EP.PeriodId
		Where	EP.mapJobID = @intJobID
			And	EP.mapJobRunDate=@dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLLeaveTreatmentDetails table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLLeaveTreatmentDetails table'

		Insert Into DataIOFMLLeaveTreatmentDetails_230 (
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
		From FMLLeaveTreatmentDetails_230 TD
		Where	TD.mapJobID = @intJobID
			And Convert(VarChar,TD.mapJobRunDate,112) = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLEmployee table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEmployee table'

		Insert Into DataIOFMLEmployee_230 (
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
			IND.CreateDate,
			IND.UpdateDate
		From FMLEmployeeIndividual_230 IND
		Left Join FMLEmployeeTaxPayer_230 TX
			On	IND.PartyID = TX.PartyId
			And IND.mapJobID=TX.mapJobID
			And TX.mapJobRunDate=@dteRunDate
			And IND.EmployerPartyId=TX.EmployerPartyId
		Left Join FMLEmployeeEmploymentInfo_230 EMP
			On	IND.PartyID = EMP.PartyId
			And IND.mapJobID=EMP.mapJobID
			And EMP.mapJobRunDate=@dteRunDate
			And IND.EmployerPartyId=EMP.EmployerPartyId
		Where
			IND.mapJobID = @intJobID
			And IND.mapJobRunDate = @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLRefReasonForLeave table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLRefReasonForLeave table'

		Insert Into DataIOFMLRefReasonForLeave_230 (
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
		From FMLRefReasonForLeave_230 REFRL
		Where	REFRL.mapJobID = @intJobID
			And	REFRL.mapJobRunDate=@dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*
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
		Move FML data Into the DataIOFMLEventProtectionEligibility table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEventProtectionEligibility table'

		Insert Into DataIOFMLEventProtectionEligibility	(
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			EventID,
			EligibilityReasonCode,
			EligibilityReasonOtherText,
			EligibilityIndicatorCode,
			SituationID,
			ProtectionTypeID,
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
			EPE.FMLEvent_EventID,
			EPE.EligibilityReasonCode,
			EPE.EligibilityReasonOtherText,
			EPE.EligibilityIndicatorCode,
			EPE.SituationID,
			EPE.ProtectionTypeID,
			EPE.CreateDate,
			EPE.UpdateDate
		From FMLEventProtectionEligibility EPE
		Where	EPE.mapJobID = @intJobID
			And	EPE.mapJobRunDate=@dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLEventWorkSchedule table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEventWorkSchedule table'

		Insert Into	DataIOFMLEventWorkSchedule (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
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
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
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
		Where	EWS.mapJobID = @intJobID
			And	EWS.mapJobRunDate=@dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
		Move FML data Into the DataIOFMLLeaveIntermittentAbsence table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLLeaveIntermittentAbsence table'

		Insert Into DataIOFMLLeaveIntermittentAbsence (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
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
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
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
		Where	EPIM.mapJobID = @intJobID
			And	EPIM.mapJobRunDate=@dteRunDate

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
		Move FML data Into the DataIOFMLRefReasonForLeaveDetailed table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLRefReasonForLeaveDetailed table'

		Insert Into DataIOFMLRefReasonForLeaveDetailed (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			ID,
			ReasonForLeaveID,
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
			REFRLD.ID,
			REFRLD.FMLRefReasonForLeave_ID,
			REFRLD.ShortDescription,
			REFRLD.LongDescription,
			REFRLD.CreateDate,
			REFRLD.UpdateDate
		From FMLRefReasonForLeaveDetailed REFRLD
		Where	REFRLD.mapJobID = @intJobID
			And	REFRLD.mapJobRunDate=@dteRunDate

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
		Move FML data Into the DataIOFMLActionHistory table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLActionHistory table'

		Insert Into DataIOFMLActionHistory (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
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
			@intJobID,
			@intJobRunLogID,
			@intDirectionFlag,
			@intSystemID,
			@intClientID,
			Null,
			Null,
			Null,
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
		Where	ACTHST.mapJobID = @intJobID
			And	ACTHST.mapJobRunDate=@dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		/**************************************************************************
		Move FML data Into the DataIOFMLEmployeeAddress table
		*************************************************************************/
		Set @varLogMsg = 'Move FML data Into the DataIOFMLEmployeeAddress table'

		Insert Into DataIOFMLEmployeeAddress (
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
			AddressSequenceID,
			RevisionID,
			AddressType,
			AddressBeginDate,
			AddressEndDate,
			AddressLine1,
			AddressLine2,
			AddressLine3,
			City,
			CounTry,
			PostalCode,
			SecondaryJurisdictionCode,
			SecondaryJurisdictionCodeType,
			DefaultIndicatorCode,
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
			AD.CounTry,
			AD.PostalCode,
			AD.SecondaryJurisdictionCode,
			AD.SecondaryJurisdictionCodeType,
			AD.DefaultIndicatorCode,
			AD.CreateDate,
			AD.UpdateDate
		From FMLEmployeeAddress AD
		Where	AD.mapJobID = @intJobID
			And AD.mapJobRunDate=@dteRunDate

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

*/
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
