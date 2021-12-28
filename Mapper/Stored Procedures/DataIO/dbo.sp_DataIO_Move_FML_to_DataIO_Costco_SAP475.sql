Create Procedure  [STAGE].sp_DataIO_Move_FML_to_DataIO_Costco_SAP475 ( 
	@intClientID int, 
	@intJobID int, 
	@intSystemID int, 
	@intDirectionFlag int) 

As Begin 
 
/****************************************************************** 
Purpose : This Proc will populate the Costco_SAP475 DataIO table(s) with FMLA data 
 
Table(s): 	DataIOFMLEvent 
			DataIOFMLEmployee
			DataIOFMLLeave
			DataIOFMLLeaveProtectionStatus
			DataIOFMLRefLeaveClassification
			DataIOFMLRefLeaveProtectionType
			DataIOFMLPolicyHolderReportGroup			
			DataIOFMLRefLeaveProtectionType
			DataIOFMLRefProtectionStatusReason
			DataIOMember
			DataIOClaim
			DataIOIndividualPlan
			DataIOClaimPayment
			DataIOClaimPaymentStatus

Inputs :	mapClientID 
			mapJobID 
			mapSystemID 
			mapDirectionFlag 
 
Returns :	None 
 
Authors :	Sean Macklin 02-Mar-2018
 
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
Declare @dteRunDate Char(8) 

Declare @dtRunDate datetime
Declare @dw8LoadJob Int

Set @varSPName = OBJECT_NAME(@@PROCID) 

Set DateFormat MDY 

Begin Try 

/****************************************************************** 
 Get JobRunLogID 
*******************************************************************/ 
	Set @varLogMsg = 'Get JobRunLogID'

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue Output 

	Set @intJobRunLogID = @vcRegValue 

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/****************************************************************** 
 Get dw8LoadJob
*******************************************************************/ 
	Set @varLogMsg = 'Get dw8LoadJob'

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'dw8LoadJob', @vcRegValue Output 

	Set @dw8LoadJob = IsNull (@vcRegValue,5644)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@dw8LoadJob As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/****************************************************************** 
 Set Run Date 
*******************************************************************/ 
	Set @varLogMsg = 'Set Run Date' 

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue Output 

	If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
	Begin
		Set @dteRunDate = Convert(VarChar,GetDate(),112)
	End
	Else
	Begin
		Set @dteRunDate = Convert(VarChar,CONVERT(datetime, @vcRegValue),112)
	End

	Set @vcRegValue = NULL 
	
	Set @dtRunDate = Substring(@dteRunDate, 5, 2) + '/' + Right(@dteRunDate, 2) + '/' + Left(@dteRunDate, 4)

	Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@dtRunDate,106) 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/************************************************************************* 
 Move FML data into the DataIOFMLEvent table 
*************************************************************************/ 
	Set @varLogMsg = 'Move FML data into the DataIOFMLEvent table' 

	Insert Into DataIOFMLEvent ( 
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
		ShortLeaveDescription,
		LeaveDescription,
		ActualDeliveryDate,
		CompleteClosedReasonCode,
		SpecialistFirstName,
		SpecialistLastName,
		CoverageType,
		CreateUserID,
		UpdateUserID,
		CreateDate,
		UpdateDate)
	Select
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		EV.mapJobRunDate,
		EV.FMLEmployee_PartyID,
		EV.EventID,
		EV.BeginDate,
		EV.EndDate,
		EV.ProjectedEndDate,
		EV.RequestDate,
		EV.LastWorkDate,
		EV.RTWDate,
		IsNull (EV.RTWDateTypeCode,''),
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
		EV.ShortLeaveDescription,
		EV.LeaveDescription,
		EV.ActualDeliveryDate,
		EV.CompleteClosedReasonCode,
		EV.SpecialistFirstName,
		EV.SpecialistLastName,
		EV.CoverageType,
		EV.CreateUserID,
		EV.UpdateUserID,
		EV.CreateDate,
		EV.UpdateDate
	From FMLEvent EV 
	Where	EV.mapJobID = @intJobID 
		And EV.mapJobRunDate = @dtRunDate 
	--  And @dteRunDate >= Convert (Char(8),Cast (Ev.BeginDate As DateTime),112)
	--  And @dteRunDate < Convert (Char(8),Cast (Ev.EndDate As DateTime),112)
		And ISNULL(HistoricIndicatorCode,'N') <> 'Y'
--		And (ISNULL(HistoricIndicatorCode,'N') <> 'Y' or @intJobId = 5712)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

/************************************************************************* 
 Move FML data into the DataIOFMLLeave table 
*************************************************************************/ 
	Set @varLogMsg = 'Move FML data into the DataIOFMLLeave table' 

	Insert Into DataIOFMLLeave ( 
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		mapDataChangeDate,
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
		UpdateDate,
		CurrentStatus) 
	Select
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		EP.mapJobRunDate,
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
		EP.UpdateDate,
		IsNull (PS.LeaveStatus,'Pending')
	From FMLEventLeavePeriod EP
		Left Join (Select FMLEvent_EventID,
						FMLEventLeavePeriod_PeriodID,
						SubString (Max (Right ('0000' + Cast (FMLEvent_EventID As VarChar(3)),4) + Case ProtectionStatusDescription
							When 'Approved' Then '6'+ProtectionStatusDescription
							When 'APPROVED-NON COUNT' Then '5Approved'
							When 'Pending' Then '4'+ProtectionStatusDescription
/*
							When 'Cancelled' Then '3'+ProtectionStatusDescription
							When 'Denied' Then '2'+ProtectionStatusDescription
*/
							When 'Denied' Then '3'+ProtectionStatusDescription
							When 'Cancelled' Then '2'+ProtectionStatusDescription
							When 'Cancelled-Error' Then '1Cancelled'
							Else '4Pending'
						End),6,25) As LeaveStatus	
					From FMLEventLeavePeriodProtectionStatus LPPS
					Where mapJobID = @intJobID
						And mapJobRunDate = @dtRunDate
					Group By FMLEvent_EventID, FMLEventLeavePeriod_PeriodID) PS
			On EP.FMLEvent_EventID = PS.FMLEvent_EventID
			And EP.PeriodID = PS.FMLEventLeavePeriod_PeriodID
	Where	EP.mapJobID = @intJobID 
		And EP.BeginDate >= '1900-01-01'
		And EP.mapJobRunDate = @dtRunDate 	
		And EP.BeginDate <= @dtRunDate	

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
		
/************************************************************************* 
 Move FML data into the DataIOFMLLeaveProtectionStatus table 
*************************************************************************/ 
	Set @varLogMsg = 'Move FML data into the DataIOFMLLeaveProtectionStatus table' 

	Insert Into DataIOFMLLeaveProtectionStatus ( 
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		mapDataChangeDate,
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
		NULL,
		NULL,
		NULL,
		EPPS.mapJobRunDate,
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
	From	FMLEventLeavePeriodProtectionStatus EPPS 
	Where	EPPS.mapJobID = @intJobID 
		And	EPPS.mapJobRunDate = @dtRunDate 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

/*************************************************************************
Move FML data into the DataIOFMLRefLeaveClassification table
*************************************************************************/
	Set @varLogMsg = 'Move FML data into the DataIOFMLRefLeaveClassification table'

	Insert Into DataIOFMLRefLeaveClassification (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClassificationID,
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
		NULL,
		NULL,
		NULL,
		REFCLS.ClassificationID,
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
	From FMLRefLeavePeriodClassification REFCLS
	Where	REFCLS.mapJobID = @intJobID
		And	REFCLS.mapJobRunDate = @dtRunDate 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

/************************************************************************* 
 Move FML data into the DataIOFMLEmployee table 
*************************************************************************/ 
	Set @varLogMsg = 'Move FML data into the DataIOFMLEmployee table' 

	
	CREATE TABLE #FMLEmployeeEmploymentInfo (
		[mapJobID] [int] NULL,
		[mapFileLoadLogID] [int] NULL,
		[mapLoadDate] [datetime] NULL DEFAULT (getdate()),
		[PartyID] [int] NOT NULL,
		[PartyIDLocationCode] [varchar](50) NULL,
		[EmployeeID] [varchar](20) NULL,
		[JobTitle] [varchar](40) NULL,
		[OriginalHireDate] [varchar](10) NULL,
		[HireDate] [varchar](10) NULL,
		[STDCoverageBeginDate] [varchar](10) NULL,
		[EconomicHardshipIndicatorCode] [char](1) NULL,
		[SpouseEmployedBySameEmployerIndicator] [char](1) NULL,
		[KeyEmployeeIndicator] [char](1) NULL,
		[ReportGroupId] [int] NULL,
		[EarningsTypeCode] [char](1) NULL,
		[WeekEarningsAmount] [decimal](12, 2) NULL,
		[CreateDate] [datetime] NULL,
		[UpdateDate] [datetime] NULL,
		[mapJobRunDate] [datetime] NULL DEFAULT (dateadd(day,datediff(day,(0),getdate()),(0))),
		[EmployerPartyID] [varchar](20) NULL
	) 

	create table #PartyIDsAndUpdateDates
	(
		PartyID int,
		UpdateDate datetime
	)

	insert into #PartyIDsAndUpdateDates
	select PartyID,
		max(UpdateDate)
	from FMLEmployeeEmploymentInfo
	where mapjobid = @IntJobID
	and mapJobRunDate = @dtRunDate 
	group by PartyID

	insert into #FMLEmployeeEmploymentInfo
	select [mapJobID]
           ,[mapFileLoadLogID]
           ,[mapLoadDate]
           ,FMLEmployeeEmploymentInfo.[PartyID]
           ,[PartyIDLocationCode]
           ,[EmployeeID]
           ,[JobTitle]
           ,[OriginalHireDate]
           ,[HireDate]
           ,[STDCoverageBeginDate]
           ,[EconomicHardshipIndicatorCode]
           ,[SpouseEmployedBySameEmployerIndicator]
           ,[KeyEmployeeIndicator]
           ,[ReportGroupId]
           ,[EarningsTypeCode]
           ,[WeekEarningsAmount]
           ,[CreateDate]
           ,FMLEmployeeEmploymentInfo.[UpdateDate]
           ,[mapJobRunDate]
           ,[EmployerPartyID]
	from FMLEmployeeEmploymentInfo
		inner join #PartyIDsAndUpdateDates
			on FMLEmployeeEmploymentInfo.PartyID = #PartyIDsAndUpdateDates.PartyID
				and FMLEmployeeEmploymentInfo.UpdateDate = #PartyIDsAndUpdateDates.UpdateDate
	where mapjobid = @intJobID
		and FMLEmployeeEmploymentInfo.mapJobRunDate = @dtRunDate


	Insert Into DataIOFMLEmployee ( 
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		mapDataChangeDate,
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
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		IND.mapJobRunDate,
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
		And	IND.mapJobID=TX.mapJobID
		And	TX.mapJobRunDate = @dtRunDate 
	Left Join #FMLEmployeeEmploymentInfo EMP
		On	IND.PartyID = EMP.PartyId
		And	IND.mapJobID=EMP.mapJobID
		And	EMP.mapJobRunDate = @dtRunDate 
	Where	IND.mapJobID = @intJobID 
		And	IND.mapJobRunDate = @dtRunDate 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

/*************************************************************************
Move FML data into the DataIOFMLPolicyHolderReportGroup table
*************************************************************************/
	Set @varLogMsg = 'Move FML data into the DataIOFMLPolicyHolderReportGroup table'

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
		NULL,
		NULL,
		NULL,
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
	Where RG.mapJobID = @intJobID
	And RG.mapJobRunDate = @dtRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
Move FML data into the DataIOFMLRefLeaveProtectionType table
*************************************************************************/
	Set @varLogMsg = 'Move FML data into the DataIOFMLRefLeaveProtectionType table'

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
		NULL,
		NULL,
		NULL,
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
	Where PT.mapJobID = @intJobID
	And PT.mapJobRunDate = @dtRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
Move FML data into the DataIOFMLRefProtectionStatusReason table
*************************************************************************/
	Set @varLogMsg = 'Move FML data into the DataIOFMLRefProtectionStatusReason table'

	Insert Into DataIOFMLRefProtectionStatusReason (
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		mapActionCode, 
		mapErrorCode, 
		mapDataChangeDate, 
		ID, 
		StatusID, 
		ShortDescription, 
		LongDescription, 
		CreateDate, 
		UpdateDate)
	Select Distinct
		@intJobID, 
		@intJobRunLogID, 
		@intDirectionFlag, 
		@intSystemID, 
		@intClientID, 
		NULL, 
		NULL, 
		NULL, 
		PSR.mapJobRunDate, 
		PSR.ID, 
		PSR.StatusID, 
		PSR.ShortDescription, 
		PSR.LongDescription, 
		PSR.CreateDate, 
		PSR.UpdateDate	
	From FMLRefProtectionStatusReason PSR
	Where PSR.mapJobID = @intJobID
	And PSR.mapJobRunDate = @dtRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
Move FML data into the DataIOFMLRefReasonForLeave table
*************************************************************************/
	Set @varLogMsg = 'Move FML data into the DataIOFMLRefReasonForLeave table'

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
		NULL,
		NULL,
		NULL,
		REFRL.[ID],
		REFRL.[CategoryID],
		REFRL.[CategoryDescription],
		REFRL.[ShortDescription],
		REFRL.[LongDescription],
		REFRL.[ReportDescription],
		REFRL.[LeavePhaseRequired],
		REFRL.[CreateDate],
		REFRL.[UpdateDate]
	From FMLRefReasonForLeave REFRL
	Where 	REFRL.mapJobID = @intJobID
		And REFRL.mapJobRunDate = @dtRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
Move FML data into the DataIOFMLEventProtectionEligibility table
*************************************************************************/
	Set @varLogMsg = 'Move FML data into the DataIOFMLEventProtectionEligibility table'

	Insert Into DataIOFMLEventProtectionEligibility (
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
		NULL,
		NULL,
		NULL,
		EPE.FMLEvent_EventID,
		EPE.EligibilityReasonCode,
		EPE.EligibilityReasonOtherText,
		EPE.EligibilityIndicatorCode,
		EPE.SituationID,
		EPE.ProtectionTypeID,
		EPE.CreateDate,
		EPE.UpdateDate
	From FMLEventProtectionEligibility EPE
	Where 
			EPE.mapJobID = @intJobID
		And	EPE.mapJobRunDate=@dtRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	create table #MaxDates
	(
		mapDataChangeDate datetime,
		TaxPayerIdentifier nvarchar(20)
	)

	insert into #MaxDates
	Select Max (R.mapDataChangeDate) ,
		R.TaxPayerIdentifier
	From dwMapRecord8ArchiveHistory R
	Where	R.mapJobId = @dw8LoadJob
	group by r.TaxpayerIdentifier	

	create index ix_maxdates_taxpayerIdentifier on #MaxDates (TaxPayerIdentifier)



/************************************************************************* 
 Move Record 8 data into the dwMapRecord8 table 
*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data into the dwMapRecord8 table' 

	Insert Into dwMapRecord8 (
		mapDataChangeDate, 
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		mapActionCode, 
		mapErrorCode, 
		CustomerIdentifier, 
		EmployeeIdentifier, 
		CompanyCode, 
		RowBeginDate, 
		RowBeginTime, 
		AccountingCode, 
		AccountingDescriptionText, 
		AverageMICPEarningsAmount, 
		BillingPropertyIdentifier, 
		ChoiceCode, 
		CommissionIndicator, 
		ComponentCode, 
		CostCenterCode, 
		DepartmentCode, 
		DepartmentLocationText, 
		DivisionIdentifier, 
		DivisionName, 
		EmployeeTypeCode, 
		EthnicGroupCode, 
		FullTimePartTimeCode, 
		FunctionalAreaDescriptionText, 
		GradeCode, 
		GrossBenefitAmount, 
		HighestEducationLevelCode, 
		HumanResourcesGeographicLocationCode, 
		HumanResourcesRepName, 
		LastIncreaseDate, 
		LobIdentifier, 
		LocationCode, 
		ManagerElectronicAddressText, 
		ManagerIdentifier, 
		ManagerName, 
		ManagerPhoneNumberText, 
		NetPayableAmount, 
		OccupationCode, 
		OrganizationGroupIdentifier, 
		PayFrequencyCode, 
		PayGroupIdentifier, 
		PhoneNumberText, 
		PayrollEmployeeIdentifier, 
		PlanCode, 
		PositionEntryCode, 
		ProfessionalExperienceDate, 
		SectorCode, 
		SubscriberIdentifier, 
		SupervisorIdentifier, 
		TaxLocationDescriptionText, 
		TerminationCode, 
		TerminationDescriptionText, 
		WagePeriodIdentifier, 
		WageRate, 
		WalkerFunctionalAreaAddress, 
		WBSCode, 
		WorkersCompensationLocationCode, 
		DepartmentDescriptionText, 
		DivisionCode, 
		JobCode, 
		JobDescriptionText, 
		WarehouseActionCode, 
		WarehouseCurrentRowIndicator, 
		WarehouseLoadTimestamp, 
		AccidentStateCode, 
		CaseNumberIdentifier, 
		DiagnosisConditionDescriptionText, 
		ElectronicAddressText, 
		FacilityCode, 
		FaxNumberText, 
		FirstOfficeVisitDate, 
		HomePhoneNumberText, 
		LastHireDate, 
		LastWorkedDate, 
		LeaveStartDate, 
		MedicalCategoryDescriptionText, 
		MiddleInitialName, 
		NextTreatmentDate, 
		ProviderCityName, 
		ProviderFaxNumberText, 
		ProviderFirstGivenName, 
		ProviderLastName, 
		ProviderMiddleInitialName, 
		ProviderPhoneNumberText, 
		ProviderPostalCode, 
		ProviderStateCode, 
		SupervisorName, 
		SupervisorPhoneNumberText, 
		TaxpayerIdentifier, 
		TaxpayerTypeCode, 
		WorkPhoneNumberText, 
		WorkedHoursQuantity, 
		AnnualSalaryAmount, 
		CityName, 
		EmployeeAdjustedHireDate, 
		EmployeeBirthDate, 
		EmployeeGEnderCode, 
		EmployeeOriginalHireDate, 
		EmployeeStatusCode, 
		FirstGivenName, 
		FirstLineAddress, 
		LastName, 
		LastPayIncreaseDate, 
		MaritalStatusCode, 
		MedicalPlanCode, 
		OriginalBenefitDate, 
		PayRate, 
		PostalCode, 
		ProcessLevelCode, 
		SalaryClassIdentifier, 
		SecondLineAddress, 
		StateCode, 
		STDPlanCode, 
		STDStartDate, 
		WorkStateCode, 
		FICATaxableIdentifier, 
		FullTimeEquivalentQuantity, 
		HighCompensationIndicator,
		fte) 
	Select
		R8.mapDataChangeDate, 
		@intJobID, 
		R8.mapJobRunLogID, 
		1, 
		R8.mapSystemID, 
		R8.mapClientID, 
		R8.mapRecordType, 
		NULL, 
		NULL, 
		R8.CustomerIdentifier, 
		R8.EmployeeIdentifier, 
		R8.CompanyCode, 
		R8.RowBeginDate, 
		R8.RowBeginTime, 
		R8.AccountingCode, 
		R8.AccountingDescriptionText, 
		R8.AverageMICPEarningsAmount, 
		R8.BillingPropertyIdentifier, 
		R8.ChoiceCode, 
		R8.CommissionIndicator, 
		R8.ComponentCode, 
		R8.CostCenterCode, 
		R8.DepartmentCode, 
		R8.DepartmentLocationText, 
		R8.DivisionIdentifier, 
		R8.DivisionName, 
		R8.EmployeeTypeCode, 
		R8.EthnicGroupCode, 
		R8.FullTimePartTimeCode, 
		R8.FunctionalAreaDescriptionText, 
		R8.GradeCode, 
		R8.GrossBenefitAmount, 
		R8.HighestEducationLevelCode, 
		R8.HumanResourcesGeographicLocationCode, 
		R8.HumanResourcesRepName, 
		R8.LastIncreaseDate, 
		R8.LobIdentifier, 
		R8.LocationCode, 
		R8.ManagerElectronicAddressText, 
		R8.ManagerIdentifier, 
		R8.ManagerName, 
		R8.ManagerPhoneNumberText, 
		R8.NetPayableAmount, 
		R8.OccupationCode, 
		R8.OrganizationGroupIdentifier, 
		R8.PayFrequencyCode, 
		R8.PayGroupIdentifier, 
		R8.PhoneNumberText, 
		R8.PayrollEmployeeIdentifier, 
		R8.PlanCode, 
		R8.PositionEntryCode, 
		R8.ProfessionalExperienceDate, 
		R8.SectorCode, 
		R8.SubscriberIdentifier, 
		R8.SupervisorIdentifier, 
		R8.TaxLocationDescriptionText, 
		R8.TerminationCode, 
		R8.TerminationDescriptionText, 
		R8.WagePeriodIdentifier, 
		R8.WageRate, 
		R8.WalkerFunctionalAreaAddress, 
		R8.WBSCode, 
		R8.WorkersCompensationLocationCode, 
		R8.DepartmentDescriptionText, 
		R8.DivisionCode, 
		R8.JobCode, 
		R8.JobDescriptionText, 
		R8.WarehouseActionCode, 
		R8.WarehouseCurrentRowIndicator, 
		R8.WarehouseLoadTimestamp, 
		R8.AccidentStateCode, 
		R8.CaseNumberIdentifier, 
		R8.DiagnosisConditionDescriptionText, 
		R8.ElectronicAddressText, 
		R8.FacilityCode, 
		R8.FaxNumberText, 
		R8.FirstOfficeVisitDate, 
		R8.HomePhoneNumberText, 
		R8.LastHireDate, 
		R8.LastWorkedDate, 
		R8.LeaveStartDate, 
		R8.MedicalCategoryDescriptionText, 
		R8.MiddleInitialName, 
		R8.NextTreatmentDate, 
		R8.ProviderCityName, 
		R8.ProviderFaxNumberText, 
		R8.ProviderFirstGivenName, 
		R8.ProviderLastName, 
		R8.ProviderMiddleInitialName, 
		R8.ProviderPhoneNumberText, 
		R8.ProviderPostalCode, 
		R8.ProviderStateCode, 
		R8.SupervisorName, 
		R8.SupervisorPhoneNumberText, 
		R8.TaxpayerIdentifier, 
		R8.TaxpayerTypeCode, 
		R8.WorkPhoneNumberText, 
		R8.WorkedHoursQuantity, 
		R8.AnnualSalaryAmount, 
		R8.CityName, 
		R8.EmployeeAdjustedHireDate, 
		R8.EmployeeBirthDate, 
		R8.EmployeeGEnderCode, 
		R8.EmployeeOriginalHireDate, 
		R8.EmployeeStatusCode, 
		R8.FirstGivenName, 
		R8.FirstLineAddress, 
		R8.LastName, 
		R8.LastPayIncreaseDate, 
		R8.MaritalStatusCode, 
		R8.MedicalPlanCode, 
		R8.OriginalBenefitDate, 
		R8.PayRate, 
		R8.PostalCode, 
		R8.ProcessLevelCode, 
		R8.SalaryClassIdentifier, 
		R8.SecondLineAddress, 
		R8.StateCode, 
		R8.STDPlanCode, 
		R8.STDStartDate, 
		R8.WorkStateCode, 
		R8.FICATaxableIdentifier, 
		R8.FullTimeEquivalentQuantity, 
		R8.HighCompensationIndicator,
		R8.fte 
	From dwMapRecord8ArchiveHistory R8
	Inner Join DataIOFMLEmployee Emp
		On	Emp.mapJobID = @intJobID
		And	Emp.TaxpayerId = R8.TaxpayerIdentifier
	inner join #MaxDates
		on R8.TaxPayerIdentifier = #MaxDates.TaxpayerIdentifier
			and R8.mapDataChangeDate = #MaxDates.mapDataChangeDate
	Where	R8.mapJobId = @dw8LoadJob
		--And R8.mapDataChangeDate = (Select Max (R.mapDataChangeDate) From dwMapRecord8ArchiveHistory R
		--							Where	R.mapJobId = @dw8LoadJob
		--								And R.TaxpayerIdentifier = R8.TaxpayerIdentifier)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	drop table #MaxDates

End Try

Begin Catch
	--Get the SP Name 
	SELECT @varSPName = OBJECT_NAME(@@PROCID) 

	-- Store the Error Message in the var 
	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 

	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 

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
