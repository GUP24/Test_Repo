Create Procedure  Stage.sp_DataIO_Move_FML_to_DataIO_WVUH_Ultimate ( 
	@intClientID int, 
	@intJobID int, 
	@intSystemID int, 
	@intDirectionFlag int) 

As Begin 
 
/****************************************************************** 
Purpose : This Proc will populate the WVUH DataIO table(s) with FMLA data 
 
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
			DataIOClaimStatus
			DataIOSTDClaimCoverage

Inputs :	mapClientID 
			mapJobID 
			mapSystemID 
			mapDirectionFlag 
 
Returns :	None 
 
Authors :	Sean Macklin 02-Mar-2018
 
History: 
 
Notes: 
 
*******************************************************************/ 
 
Declare @varSPName varchar(100) 
Declare @varLogMsg varchar(255) 

Declare @intJobRunLogID int 
Declare @vcRegValue varchar(255) 
Declare @dteRunDate Char(8) 
Declare @dtRunDate datetime
Declare @CustomerIdentifier Int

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
		EV.CreateUserID,
		EV.UpdateUserID,
		EV.CreateDate,
		EV.UpdateDate
	From FMLEvent EV 
	Where	EV.mapJobID = @intJobID 
		And EV.mapJobRunDate = @dtRunDate 
		And IsNull (HistoricIndicatorCode,'N') <> 'Y'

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
	Left Join (Select
					FMLEvent_EventID,
					FMLEventLeavePeriod_PeriodID,
					SubString (Max (Right ('0000' + Cast (FMLEvent_EventID As VarChar(3)),4) + Case ProtectionStatusDescription
																									When 'Approved' Then '6'+ProtectionStatusDescription
																									When 'APPROVED-NON COUNT' Then '5Approved'
																									When 'Pending' Then '4'+ProtectionStatusDescription
																									When 'Cancelled' Then '3'+ProtectionStatusDescription
																									When 'Denied' Then '2'+ProtectionStatusDescription
																									When 'Cancelled-Error' Then '1Cancelled'
																									Else '4Pending'
																								End),6,25) As LeaveStatus	
					From FMLEventLeavePeriodProtectionStatus LPPS
					Where	mapJobID = @intJobID
						And mapJobRunDate = @dtRunDate
					Group By
						FMLEvent_EventID,
						FMLEventLeavePeriod_PeriodID) PS
			On	EP.FMLEvent_EventID = PS.FMLEvent_EventID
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
	
	Create Table #FMLEmployeeEmploymentInfo (
		mapJobID int NULL,
		mapFileLoadLogID int NULL,
		mapLoadDate datetime NULL DEFAULT (getdate()),
		PartyID int NOT NULL,
		PartyIDLocationCode varchar(50) NULL,
		EmployeeID varchar(20) NULL,
		JobTitle varchar(40) NULL,
		OriginalHireDate varchar(10) NULL,
		HireDate varchar(10) NULL,
		STDCoverageBeginDate varchar(10) NULL,
		EconomicHardshipIndicatorCode char(1) NULL,
		SpouseEmployedBySameEmployerIndicator char(1) NULL,
		KeyEmployeeIndicator char(1) NULL,
		ReportGroupId int NULL,
		EarningsTypeCode char(1) NULL,
		WeekEarningsAmount decimal(12, 2) NULL,
		CreateDate datetime NULL,
		UpdateDate datetime NULL,
		mapJobRunDate datetime NULL DEFAULT (dateadd(day,datediff(day,(0),getdate()),(0))),
		EmployerPartyID varchar(20) NULL
	) 

	Create Table #PartyIDsAndUpdateDates
	(
		PartyID int,
		UpdateDate datetime
	)

	Insert Into #PartyIDsAndUpdateDates
	Select
		PartyID,
		Max(UpdateDate)
	From FMLEmployeeEmploymentInfo
	Where	mapjobid = @IntJobID
		And mapJobRunDate = @dtRunDate 
	Group by PartyID

	Insert Into #FMLEmployeeEmploymentInfo
	Select
		EI.mapJobID,
        EI.mapFileLoadLogID,
        EI.mapLoadDate,
        EI.PartyID,
        EI.PartyIDLocationCode,
        EI.EmployeeID,
        EI.JobTitle,
        EI.OriginalHireDate,
        EI.HireDate,
        EI.STDCoverageBeginDate,
        EI.EconomicHardshipIndicatorCode,
        EI.SpouseEmployedBySameEmployerIndicator,
        EI.KeyEmployeeIndicator,
        EI.ReportGroupId,
        EI.EarningsTypeCode,
        EI.WeekEarningsAmount,
        EI.CreateDate,
        EI.UpdateDate,
        EI.mapJobRunDate,
        EI.EmployerPartyID
	From FMLEmployeeEmploymentInfo EI
	Inner Join #PartyIDsAndUpdateDates UD
		On	EI.PartyID = UD.PartyID
		And EI.UpdateDate = UD.UpdateDate
	Where	mapjobid = @intJobID
		And EI.mapJobRunDate = @dtRunDate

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

/*************************************************************************
Move TCS data into the DataIOTCSCoverage table
*************************************************************************/
	Set @varLogMsg = 'Move TCS data into the DataIOTCSCoverage table'

	Insert Into DataIOTCSCoverage (
		mapDataChangeDate,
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
		Product,
		Policy,
		Division,
		PolicyEligibilityGroupClass,
		Choice,
		EffectiveDateofEmployeeCoverage,
		CoverageTerminationDate,
		Earnings,
		EarningsPeriod,
		EmployeePostTaxContribution)
	Select Distinct
		GETDATE(),
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		'03',
		C.CustomerNumber,
		C.EmployeeID,
		C.ProductID,
		C.PolicyID,
		C.DivisionID,
		C.EligibleGroupLabelCode,
		C.ChoiceID,
		C.IndividualCoverageEffectiveDate,
		C.IndividualCoverageTerminationDate,
		C.PlanEarningsAmount,
		C.EarningFrequencyModeCode,
		C.EmployeeAfterTaxContributionPercentage
	From
		tcsIndividualCoverageInfo C
	Where
		C.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************                                    
 Move FML data into the DataIOFMLEventSTDClaim table                                    
*************************************************************************/                                     
	Set @varLogMsg = 'Move FML data into the DataIOFMLEventSTDClaim table'                      
	                                    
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
		NULL,
		NULL,
		NULL,
		EVSTD.FMLEvent_EventID,
		EVSTD.ClaimID,
		EVSTD.ClaimSystemCode,
		EVSTD.CreateDate,
		EVSTD.UpdateDate
	From FMLEventSTDClaim EVSTD
	Where	EVSTD.mapJobID = @intJobID                                    
		And Convert(VarChar,EVSTD.mapJobRunDate,112) = @dteRunDate   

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
		On Individual.CustomerID = TaxPayer.CustomerID		
	Inner Join basIndividualName IName
		On Individual.CustomerID = IName.CustomerID
		And IName.BeginRowDate = (Select Max (N2.BeginRowDate) From basIndividualName N2 Where N2.CustomerID = IName.CustomerID)
	Left Join basIndividualAddress IAddress
		On Individual.CustomerID = IAddress.CustomerID		
	Where	IAddress.LocationStatusCode = 'PMN'
		And Individual.mapJobID = @intJobID
		And IName.mapJobID = @intJobID
		And IAddress.mapJobID = @intJobID
		And TaxPayer.mapJobID = @intJobID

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
			 or (IsNull(IAddress.EndDate, '1900-01-01') = @dtRunDate))	
			 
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
Move BAS data Into the DataIOSTDClaimCoverage table                                                                                      
*************************************************************************/                                                                                       
	Set  @varLogMsg = 'Move BAS data Into the DataIOSTDClaimCoverage table'

	Insert Into DataIOSTDClaimCoverage (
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
		InvalidReasonCode,
		ClaimantCustomerID,
		PlanEarningsAmount,
		EarningsFrequencyModeCode,
		EmployeeAlterTaxContributionPercent,
		EmployeeAlterTaxOverrideCode,
		PlanEliminationQuantity,
		PlanEliminationModeCode,
		PlanEliminationPeriodEndDate,
		DurationBasisCode,
		PlanMaximumDurationQuantity,
		PlanMaximumDurationModeCode,
		PlanMaximumDurationDate,
		PlanBasicBenefitAmount,
		PlanMinimumBenefitAmount,
		UserEliminationDayQuantity,
		UserEliminationPeriodEndDate,
		UserMaximumDurationQuantity,
		UserMaximumDurationModeCode,
		UserMaximumDurationDayQuantity,
		UserMaximumDurationDate,
		CGFSBenefitPercent,
		WorkWeekQuantity,
		MonthlyBasisCode,
		ClaimPayFrequencyCode,
		ExtractDate)                                                                                 
	Select Distinct
		@intJobID,																--mapJobID
		@intJobRunLogID,														--mapJobRunLogID
		@intDirectionFlag,														--mapDirectionFlag
		@intSystemID,															--mapSystemID
		@intClientID,															--mapClientID
		Null,																	--mapRecordType
		Null,																	--mapActionCode
		Null,																	--mapErrorCode
		Null,																	--ClientGroupID
		Null,																	--ClientKey
		C.ClaimantCustomerID,													--SubscriberID
		C.ClaimantCustomerID,													--MemberID
		C.ClaimID,																--ClaimID
		C.BeginRowDate,															--BeginRowDate
		C.EndRowDate,															--EndRowDate
		C.RowCreateDate,														--RowCreateDate
		C.UserCreateID,															--UserCreateID
		C.UserUpdateID,															--UserUpdateID
		C.InvalidReasonCode,													--InvalidReasonCode
		C.ClaimantCustomerID,													--ClaimantCustomerID
		C.PlanEarningsAmount,													--PlanEarningsAmount
		C.EarningsFrequencyModeCode,											--EarningsFrequencyModeCode
		C.EmployeeAlterTaxContributionPercent,									--EmployeeAlterTaxContributionPercent
		C.EmployeeAlterTaxOverrideCode,											--EmployeeAlterTaxOverrideCode
		C.PlanEliminationQuantity,												--PlanEliminationQuantity
		C.PlanEliminationModeCode,												--PlanEliminationModeCode
		C.PlanEliminationPeriodEndDate,											--PlanEliminationPeriodEndDate
		C.DurationBasisCode,													--DurationBasisCode
		C.PlanMaximumDurationQuantity,											--PlanMaximumDurationQuantity
		C.PlanMaximumDurationModeCode,											--PlanMaximumDurationModeCode
		C.PlanMaximumDurationDate,												--PlanMaximumDurationDate
		C.PlanBasicBenefitAmount,												--PlanBasicBenefitAmount
		C.PlanMinimumBenefitAmount,												--PlanMinimumBenefitAmount
		C.UserEliminationDayQuantity,											--UserEliminationDayQuantity
		C.UserEliminationPeriodEndDate,											--UserEliminationPeriodEndDate
		C.UserMaximumDurationQuantity,											--UserMaximumDurationQuantity
		C.UserMaximumDurationModeCode,											--UserMaximumDurationModeCode
		C.UserMaximumDurationDayQuantity,										--UserMaximumDurationDayQuantity
		C.UserMaximumDurationDate,												--UserMaximumDurationDate
		C.CGFSBenefitPercent,													--CGFSBenefitPercent
		C.WorkWeekQuantity,														--WorkWeekQuantity
		C.MonthlyBasisCode,														--MonthlyBasisCode
		C.ClaimPayFrequencyCode,												--ClaimPayFrequencyCode
		C.ExtractDate															--ExtractDate
	From basSTDClaimCoverage C
	Where
		C.mapJobId = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 Move Record 8 data into the dwMapRecord8 table
*************************************************************************/
	Set @varLogMsg = 'Move BAS data into the dwMapRecord8 table'

	Select @CustomerIdentifier = SourceExternalID
	From mapEmployers me
	Inner Join mapJobs mj
		On me.mapEmployersID = mj.mapEmployersID
	Where mj.mapJobsID = @intJobID
	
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
		HighCompensationIndicator)
	Select mapDataChangeDate,
		@intJobID,
		mapJobRunLogID,
		1,
		mapSystemID,
		mapClientID,
		mapRecordType,
		NULL,
		NULL,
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
		HighCompensationIndicator
	From dwMapRecord8ArchiveHistory R8
	Where	R8.CustomerIdentifier = @CustomerIdentifier
		And R8.mapDataChangeDate = (Select Top 1 R.mapDataChangeDate From dwMapRecord8ArchiveHistory R
									Where	R.CustomerIdentifier = @CustomerIdentifier
										And R.TaxpayerIdentifier = R8.TaxpayerIdentifier
									Order By R.mapDataChangeDate Desc)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

End Try

Begin Catch
	--Get the SP Name 
	SELECT @varSPName = OBJECT_NAME(@@PROCID) 

	-- Store the Error Message in the var 
	Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 

	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varLogMsg = @varSPName + ' :: ' + ISNULL(@varLogMsg,'') 

	/************************************************************************* 
	Log Error and Conclude Job Logging to mapDataProcessorMonitor 
	*************************************************************************/ 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0,0 

	RaisError(@varLogMsg, 16, 1) 
 
End Catch
 
End
Go

Exec dba.stagetodbo
Go
