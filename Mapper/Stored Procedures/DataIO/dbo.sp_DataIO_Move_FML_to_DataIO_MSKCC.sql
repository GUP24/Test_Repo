Create Procedure  stage.sp_DataIO_Move_FML_to_DataIO_MSKCC( 
	@intClientID int, 
	@intJobID int, 
	@intSystemID int, 
	@intDirectionFlag int) 

As Begin 
 
/****************************************************************** 
Purpose : This Proc will populate the MSKCC DataIO table(s) with FMLA data 
 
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
 
Authors :	Sean Macklin	01-Sep-2017
 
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
		And Convert(VarChar,EV.mapJobRunDate,112) = @dteRunDate 
	--  And @dteRunDate >= Convert (Char(8),Cast (Ev.BeginDate As DateTime),112)  
	--  And @dteRunDate < Convert (Char(8),Cast (Ev.EndDate As DateTime),112)  
		And ISNULL(HistoricIndicatorCode,'N') <> 'Y'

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
		PS.LeaveStatus
	From FMLEventLeavePeriod EP
		Inner Join (Select FMLEvent_EventID,
						FMLEventLeavePeriod_PeriodID,
						SubString (Max (Right ('0000' + Cast (FMLEvent_EventID As VarChar(3)),4) + Case ProtectionStatusDescription
							When 'Approved' Then '6'+ProtectionStatusDescription
							When 'APPROVED-NON COUNT' Then '6'+ProtectionStatusDescription
							When 'Pending' Then '4'+ProtectionStatusDescription
							When 'Cancelled' Then '3'+ProtectionStatusDescription
							When 'Denied' Then '2'+ProtectionStatusDescription
							When 'Cancelled-Error' Then '1'+ProtectionStatusDescription
							Else '4Pending'
						End),6,25) As LeaveStatus	
					From FMLEventLeavePeriodProtectionStatus LPPS
					Where mapJobID = @intJobID
						And mapJobRunDate = @dtRunDate
					Group By FMLEvent_EventID, FMLEventLeavePeriod_PeriodID) PS
			On EP.FMLEvent_EventID = PS.FMLEvent_EventID
			And EP.PeriodID = PS.FMLEventLeavePeriod_PeriodID
	Where	EP.mapJobID = @intJobID 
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
		And	Convert(VarChar,EPPS.mapJobRunDate,112) = @dteRunDate 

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
		And	Convert(VarChar,REFCLS.mapJobRunDate,112) = @dteRunDate 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

/************************************************************************* 
 Move FML data into the DataIOFMLEmployee table 
*************************************************************************/ 
	Set @varLogMsg = 'Move FML data into the DataIOFMLEmployee table' 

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
		And	Convert(VarChar,TX.mapJobRunDate,112) = @dteRunDate 
	Left Join FMLEmployeeEmploymentInfo EMP
		On	IND.PartyID = EMP.PartyId
		And	IND.mapJobID=EMP.mapJobID
		And	Convert(VarChar,EMP.mapJobRunDate,112) = @dteRunDate 
	Where	IND.mapJobID = @intJobID 
		And	Convert(VarChar,IND.mapJobRunDate,112) = @dteRunDate 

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
	And Convert(VarChar,RG.mapJobRunDate,112) = @dteRunDate   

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
	And Convert(VarChar,PT.mapJobRunDate,112) = @dteRunDate   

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
	And Convert(VarChar,PSR.mapJobRunDate,112) = @dteRunDate   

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
		And Convert(VarChar,REFRL.mapJobRunDate,112) = @dteRunDate   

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
		And	EPE.mapJobRunDate=@dteRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
	Move FML data into the DataIOFMLLeaveIntermittentAbsence table
	*************************************************************************/
	Set @varLogMsg = 'Move FML data into the DataIOFMLLeaveIntermittentAbsence table'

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
		NULL,
		NULL,
		NULL,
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
	Where R8.mapArchiveIsCurrent = 1 
		And R8.CustomerIdentifier = @CustomerIdentifier
		And R8.mapDataChangeDate = (Select Top 1 R.mapDataChangeDate From dwMapRecord8ArchiveHistory R
									Where R.mapArchiveIsCurrent = 1 
										And R.CustomerIdentifier = @CustomerIdentifier
										And R.TaxpayerIdentifier = R8.TaxpayerIdentifier
									Order By R.mapDataChangeDate Desc)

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
 Move BAS data into the DataIOClaimPayment table
*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data into the DataIOClaimPayment table'  

	Insert Into DataIOClaimPayment (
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
		ClaimPaymentID,
		BeginRowDate,
		EndRowDate,
		ClaimPaymentRecordCreateTimestamp,
		ServiceTypeCode,
		PaymentTypeCode,
		PaymentScheduleUserID,
		ApproverUserID,
		CompanyFundCode,
		CompanyFundBankID,
		CompanyFundBankSequenceID,
		ClaimPaymentTransmissionMethodCode,
		DirectDepositCode,
		ClaimPaymentAmount,
		PayeeCustomerID,
		PayeeInternalSequenceID,
		RoutingMethodCode,
		ReissueCode,
		PaymentPeriodBeginDate,
		PaymentPeriodEndDate,
		ClaimPaymentDisplayID,
		PolicyFICAMatchIndicatorCode,
		AlternateFundingTypeCode,
		CheckDate,
		ExtractDate)
	Select Distinct
		@intJobID,								-- [mapJobID]
		@intJobRunLogID,						-- [mapJobRunLogID]
		@intDirectionFlag,						-- [mapDirectionFlag]
		@intSystemID,							-- [mapSystemID]
		@intClientID,							-- [mapClientID]
		NULL,									-- [mapRecordType]
		NULL,									-- [mapActionCode]
		NULL,									-- [mapErrorCode]
		NULL,									-- [ClientGroupID]
		NULL,									-- [ClientKey]
		CL.ClaimantCustomerID,					-- SubscriberID
		CL.ClaimantCustomerID,					-- MemberID
		C.ClaimID,								-- [ClaimID]
		C.ClaimPaymentID,						-- [ClaimPaymentID]
		C.BeginRowDate,							-- [BeginRowDate]
		C.EndRowDate,							-- [EndRowDate]
		C.ClaimPaymentRecordCreateTimestamp,	-- [ClaimPaymentRecordCreateTimestamp]
		C.ServiceTypeCode,						-- [ServiceTypeCode]
		C.PaymentTypeCode,						-- [PaymentTypeCode]
		C.PaymentScheduleUserID,				-- [PaymentScheduleUserID]
		C.ApproverUserID,						-- [ApproverUserID]
		C.CompanyFundCode,						-- [CompanyFundCode]
		C.CompanyFundBankID,					-- [CompanyFundBankID]
		C.CompanyFundBankSequenceID,			-- [CompanyFundBankSequenceID]
		C.ClaimPaymentTransmissionMethodCode,	-- [ClaimPaymentTransmissionMethodCode]
		C.DirectDepositCode,					-- [DirectDepositCode]
		C.ClaimPaymentAmount,					-- [ClaimPaymentAmount]
		C.PayeeCustomerID,						-- [PayeeCustomerID]
		C.PayeeInternalSequenceID,				-- [PayeeInternalSequenceID]
		C.RoutingMethodCode,					-- [RoutingMethodCode]
		C.ReissueCode,							-- [ReissueCode]
		C.PaymentPeriodBeginDate,				-- [PaymentPeriodBeginDate]
		C.PaymentPeriodEndDate,					-- [PaymentPeriodEndDate]
		C.ClaimPaymentDisplayID,				-- [ClaimPaymentDisplayID]
		C.PolicyFICAMatchIndicatorCode,			-- [PolicyFICAMatchIndicatorCode]
		C.AlternateFundingTypeCode,				-- [AlternateFundingTypeCode]
		C.CheckDate,							-- [CheckDate]
		C.ExtractDate							-- [ExtractDate]
	From basClaimPayment C
	Inner Join basClaim CL
	On CL.mapJobId = C.mapJobId
		And CL.ClaimId = C.ClaimId
	Where C.mapJobID = @intJobID

	Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

/*************************************************************************  
 Move BAS data into the DataIOClaimPaymentStatus table  
*************************************************************************/   
	Set @varLogMsg = 'Move BAS data into the DataIOClaimPaymentStatus table'

	Insert Into DataIOClaimPaymentStatus (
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
		ClaimPaymentID,
		PaymentStatusRecordCreateTimestamp,
		BeginRowDate,
		EndRowDate,
		UserCreateID,
		ClaimPaymentStatusCode,
		SourceModuleID,
		BatchCycleDate,
		ExtractDate)
	Select Distinct
		@intJobID,								-- [mapJobID]
		@intJobRunLogID,						-- [mapJobRunLogID]
		@intDirectionFlag,						-- [mapDirectionFlag]
		@intSystemID,							-- [mapSystemID]
		@intClientID,							-- [mapClientID]
		NULL,									-- [mapRecordType]
		NULL,									-- [mapActionCode]
		NULL,									-- [mapErrorCode]
		NULL,									-- [ClientGroupID]
		NULL,									-- [ClientKey]
		CL.ClaimantCustomerID,					-- SubscriberID
		CL.ClaimantCustomerID,					-- MemberID
		C.ClaimID,								-- [ClaimID]
		C.ClaimPaymentID,						-- [ClaimPaymentID]
		C.PaymentStatusRecordCreateTimestamp,	-- [PaymentStatusRecordCreateTimestamp]
		C.BeginRowDate,							-- [BeginRowDate]
		C.EndRowDate,							-- [EndRowDate]
		C.UserCreateID,							-- [UserCreateID]
		C.ClaimPaymentStatusCode,				-- [ClaimPaymentStatusCode]
		C.SourceModuleID,						-- [SourceModuleID]
		C.BatchCycleDate,						-- [BatchCycleDate]
		C.ExtractDate							-- [ExtractDate]
	From basClaimPaymentStatus C
	Inner Join basClaim CL
	On CL.mapJobId = C.mapJobId
		And CL.ClaimId = C.ClaimId
	Where C.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************  
 Move BAS data into the DataIOIndividualPlan table  
*************************************************************************/   
	Set @varLogMsg = 'Move BAS data into the DataIOIndividualPlan table'  

	Insert Into DataIOIndividualPlan (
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
		PlanID,
		BeginRowDate,
		EndRowDate,
		RowCreateDate,
		AgreementID,
		PackageID,
		ProductID, 
		ProductEligibilityGroupID,
		EligibilityGroupLabelCode,  
		ChoiceID,
		PlanLevelCode,
		UserCreateID,
		UserUpdateID, 
		InvalidReasonCode,
		ExtractDate)
	Select
		@intJobID,								-- mapJobID  
		@intJobRunLogID,						-- mapJobRunLogID  
		@intDirectionFlag,						-- mapDirectionFlag  
		@intSystemID,							-- mapSystemID  
		@intClientID,							-- mapClientID  
		NULL,									-- mapRecordType  
		NULL,									-- mapActionCode  
		NULL,									-- mapErrorCode  
		NULL,									-- ClientGroupID  
		NULL,									-- ClientKey  
		IA.ClaimantCustomerID,					-- SubscriberID  
		IA.ClaimantCustomerID,					-- MemberID  
		I.ClaimID,								-- ClaimID  
		I.PlanID,								-- PlanID  
		I.BeginRowDate,							-- BeginRowDate  
		I.EndRowDate,							-- EndRowDate  
		I.RowCreateDate,						-- RowCreateDate  
		I.AgreementID,							-- AgreementID  
		I.PackageID,							-- PackageID  
		I.ProductID,							-- ProductID  
		I.ProductEligibilityGroupID,			-- ProductEligibilityGroupID  
		I.EligibilityGroupLabelCode,			-- EligibilityGroupLabelCode  
		I.ChoiceID,								-- ChoiceID  
		I.PlanLevelCode,						-- PlanLevelCode  
		I.UserCreateID,							-- UserCreateID  
		I.UserUpdateID,							-- UserUpdateID  
		I.InvalidReasonCode,					-- InvalidReasonCode  
		I.ExtractDate							-- ExtractDate   
	From basIndividualPlan I  
	Inner Join basIndividualAgreement IA  
		On	I.ClaimID = IA.ClaimID  
		And	I.mapJobID = IA.mapJobID  
	Where
		I.mapJobId = @intJobID  
	     
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  
/*************************************************************************                                                      
 Move BAS data into the DataIOComponentPayee table                                                      
*************************************************************************/                                                       
	Set @varLogMsg = 'Move BAS data into the DataIOComponentPayee table'                                                      
	                                                      
	Insert Into DataIOComponentPayee (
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
	Select
		@intJobID,								--mapJobID
		@intJobRunLogID,						--mapJobRunLogID
		@intDirectionFlag,						--mapDirectionFlag
		@intSystemID,							--mapSystemID
		@intClientID,							--mapClientID
		NULL,									--mapRecordType
		NULL,									--mapActionCode
		NULL,									--mapErrorCode
		NULL,									--ClientGroupID
		NULL,									--ClientKey
		IsNull (C.PayeeCustomerID,CL.ClaimantCustomerID),						--SubscriberID
		IsNull (C.PayeeCustomerID,CL.ClaimantCustomerID),						--MemberID
		C.ClaimID,								--ClaimID
		C.PaymentTypeCode,						--PaymentTypeCode
		C.ComponentCode,						--ComponentCode
		C.BeginDate,							--BeginDate
		C.SecondaryJurisdictionCode,			--SecondaryJurisdictionCode
		C.PayeeCustomerID,						--PayeeCustomerID
		C.PayeeInternalSequenceID,				--PayeeInternalSequenceID
		C.PayeeRecordCreateTimestamp,			--PayeeRecordCreateTimestamp
		C.AssignorCustomerID,					--AssignorCustomerID
		C.AssignorInternalSequenceID,			--AssignorInternalSequenceID
		C.BeginRowDate,							--BeginRowDate
		C.EndRowDate,							--EndRowDate
		C.SecondaryJurisdictionTypeCode,		--SecondaryJurisdictionTypeCode
		C.EndDate,								--EndDate
		C.RowCreateDate,						--RowCreateDate
		C.UserCreateID,							--UserCreateID
		C.UserUpdateID,							--UserUpdateID
		C.ComponentAmount,						--ComponentAmount
		C.ServiceTypeCode,						--ServiceTypeCode
		C.AdvicetoPayServiceBenefitPercent,		--AdvicetoPayServiceBenefitPercent
		C.BatchProcessCode,						--BatchProcessCode
		C.PayeeCurrentStatusCode,				--PayeeCurrentStatusCode
		C.DeleteDate,							--DeleteDate
		C.ExtractDate							--ExtractDate
	From basComponentPayee C
	Inner join DataIOClaim Cl
		On CL.ClaimID = C.ClaimId
	Where
			C.mapJobId = @intJobID                                
		And (	C.PayeeCustomerID Is Not Null
			 or ComponentCode = 'NPP')

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
Move BAS data Into the DataIOComponentPayeeHist table
*************************************************************************/
	Set @varLogMsg = 'Move BAS data Into the DataIOComponentPayeeHist table'

	Insert Into DataIOComponentPayeeHst (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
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
		@intJobID,						-- mapJobID
		@intJobRunLogID,				-- mapJobRunLogID
		@intDirectionFlag,				-- mapDirectionFlag
		@intSystemID,					-- mapSystemID
		@intClientID,					-- mapClientID
		NULL,							-- mapRecordType
		NULL,							-- mapActionCode
		NULL,							-- mapErrorCode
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
	Inner join DataIOClaim Cl
		On CL.ClaimID = C.ClaimId
	Where
		C.mapJobId = @intJobID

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
 Move BAS data Into the DataIOLTDClaimCoverage table  
*************************************************************************/   
	Set @varLogMsg = 'Move BAS data Into the DataIOLTDClaimCoverage table'

	Insert Into DataIOLTDClaimCoverage (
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
		RetirementPriorYearContributionAmount,
		EmployeeAlterTaxContributionPercent,
		EmployeeAlterTaxOverrideCode,
		PlanEliminationQuantity,
		PlanEliminationModeCode,
		PlanEliminationPeriodEndDate,
		PlanDefinitionDisabilityTransitionDate,
		PlanMaximumDurationQuantity,
		PlanMaximumDurationModeCode,
		PlanMaximumDurationDate,
		DurationBasisCode,
		MonthEndAdjustmentCode,
		InterimPlanDurationDate,
		PlanBasicBenefitAmount,
		PlanMinimumBenefitAmount,
		PlanPensionBenefitAmount,
		RiderTypeCode,
		UserMaximumDurationModeCode,
		UserEliminationDayQuantity,
		UserEliminationPeriodEndDate,
		UserDefinitionDisabilityTransitionDate,
		UserMaximumDurationQuantity,
		UserMaximumDurationDayQuantity,
		UserMaximumDurationDate,
		CGFSBenefitPercent,
		WorkWeekQuantity,
		MonthlyBasisCode,
		ClaimPayFrequencyCode,
		PlanDurationRemainderQuantity,
		PlanDurationRemainderModeCode,
		ExtractDate)
	Select Distinct
		@intJobID,											-- mapJobID
		@intJobRunLogID,									-- mapJobRunLogID
		@intDirectionFlag,									-- mapDirectionFlag
		@intSystemID,										-- mapSystemID
		@intClientID,										-- mapClientID
		Null,												-- mapRecordType
		Null,												-- mapActionCode
		Null,												-- mapErrorCode
		Null,												-- ClientGroupID
		Null,												-- ClientKey
		C.ClaimantCustomerID,								-- SubscriberID
		C.ClaimantCustomerID,								-- MemberID
		C.ClaimID,											-- ClaimID
		C.BeginRowDate,										-- BeginRowDate
		C.EndRowDate,										-- EndRowDate
		C.RowCreateDate,									-- RowCreateDate
		C.UserCreateID,										-- UserCreateID
		C.UserUpdateID,										-- UserUpdateID
		C.InvalidReasonCode,								-- InvalidReasonCode
		C.ClaimantCustomerID,								-- ClaimantCustomerID
		C.PlanEarningsAmount,								-- PlanEarningsAmount
		C.EarningsFrequencyModeCode,						-- EarningsFrequencyModeCode
		C.RetirementPriorYearContributionAmount,			-- RetirementPriorYearContributionAmount
		C.EmployeeAlterTaxContributionPercent,				-- EmployeeAlterTaxContributionPercent
		C.EmployeeAlterTaxOverrideCode,						-- EmployeeAlterTaxOverrideCode
		C.PlanEliminationQuantity,							-- PlanEliminationQuantity
		C.PlanEliminationModeCode,							-- PlanEliminationModeCode
		C.PlanEliminationPeriodEndDate,						-- PlanEliminationPeriodEndDate
		C.PlanDefinitionDisabilityTransitionDate,			-- PlanDefinitionDisabilityTransitionDate
		C.PlanMaximumDurationQuantity,						-- PlanMaximumDurationQuantity
		C.PlanMaximumDurationModeCode,						-- PlanMaximumDurationModeCode
		C.PlanMaximumDurationDate,							-- PlanMaximumDurationDate
		C.DurationBasisCode,								-- DurationBasisCode
		C.MonthEndAdjustmentCode,							-- MonthEndAdjustmentCode
		C.InterimPlanDurationDate,							-- InterimPlanDurationDate
		C.PlanBasicBenefitAmount,							-- PlanBasicBenefitAmount
		C.PlanMinimumBenefitAmount,							-- PlanMinimumBenefitAmount
		C.PlanPensionBenefitAmount,							-- PlanPensionBenefitAmount
		C.RiderTypeCode,									-- RiderTypeCode
		C.UserMaximumDurationModeCode,						-- UserMaximumDurationModeCode
		C.UserEliminationDayQuantity,						-- UserEliminationDayQuantity
		C.UserEliminationPeriodEndDate,						-- UserEliminationPeriodEndDate
		C.UserDefinitionDisabilityTransitionDate,			-- UserDefinitionDisabilityTransitionDate
		C.UserMaximumDurationQuantity,						-- UserMaximumDurationQuantity
		C.UserMaximumDurationDayQuantity,					-- UserMaximumDurationDayQuantity
		C.UserMaximumDurationDate,							-- UserMaximumDurationDate
		C.CGFSBenefitPercent,								-- CGFSBenefitPercent
		C.WorkWeekQuantity,									-- WorkWeekQuantity
		C.MonthlyBasisCode,									-- MonthlyBasisCode
		C.ClaimPayFrequencyCode,							-- ClaimPayFrequencyCode
		C.PlanDurationRemainderQuantity,					-- PlanDurationRemainderQuantity
		C.PlanDurationRemainderModeCode,					-- PlanDurationRemainderModeCode
		C.ExtractDate										-- ExtractDate
	From basLTDClaimCoverage C
	Where C.mapJobId = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************                                            
 Move BAS data into the DataIOClaimantInfo table                                            
*************************************************************************/                                             
	SET  @varLogMsg = 'Move BAS data into the DataIOClaimantInfo table'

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
 Move BAS data into the DataIOClaimPaymentDetail table
*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data into the DataIOClaimPaymentDetail table'  

	Insert Into DataIOClaimPaymentDetail (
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
		ClaimPaymentID,
		BeginRowDate,
		EndRowDate,
		ComponentCode,
		BeginDate,
		SecondaryJurisdictionCode,
		SecondaryJurisdictionTypeCode,
		EndDate,
		ComponentAmount,
		AdvisetoPayServiceBenefitPercent,
		EOBTextID,
		ExtractDate)
	Select Distinct
		@intJobID,								-- [mapJobID]
		@intJobRunLogID,						-- [mapJobRunLogID]
		@intDirectionFlag,						-- [mapDirectionFlag]
		@intSystemID,							-- [mapSystemID]
		@intClientID,							-- [mapClientID]
		NULL,									-- [mapRecordType]
		NULL,									-- [mapActionCode]
		NULL,									-- [mapErrorCode]
		NULL,									-- [ClientGroupID]
		NULL,									-- [ClientKey]
		CL.ClaimantCustomerID,					-- [SubscriberID]
		CL.ClaimantCustomerID,					-- [MemberID]	
		C.ClaimID,								-- [ClaimID]
		C.ClaimPaymentID,						-- [ClaimPaymentID]
		C.BeginRowDate,							-- [BeginRowDate]
		C.EndRowDate,							-- [EndRowDate]
		C.ComponentCode,						-- [ComponentCode]
		C.BeginDate,							-- [BeginDate]
		C.SecondaryJurisdictionCode,			-- [SecondaryJurisdictionCode]
		C.SecondaryJurisdictionTypeCode,		-- [SecondaryJurisdictionTypeCode]
		C.EndDate,								-- [EndDate]
		C.ComponentAmount,						-- [ComponentAmount]
		C.AdvisetoPayServiceBenefitPercent,		-- [AdvisetoPayServiceBenefitPercent]
		C.EOBTextID,							-- [EOBTextID]
		C.ExtractDate							-- [ExtractDate]
	From basClaimPaymentDetail C
	Inner Join basClaim CL
		On CL.mapJobId = C.mapJobId
		And C.ClaimId = Cl.ClaimId
	Where C.mapJobID = @intJobID
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
Move BAS data into the DataIOClaimDiagnosis table
*************************************************************************/
	Set @varLogMsg = 'Move BAS data into the DataIOClaimDiagnosis table'

	Insert Into DataIOClaimDiagnosis (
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
		SourceClaimID,
		ClaimSourceSystemCode,
		ProductCode,
		DiagnosisSourceClaimID,
		DiagnosisSorceSystemCode,
		NavilinkClaimID,
		OriginalDiagnosisCode,
		OriginalDiagnosisTypeID,
		OriginalDiagnosisSystemCode,
		OriginalDianosisEffectiveDate,
		OriginalDiagnosisStatusCode,
		PrimaryDiagnosisCode,
		PrimaryDiagnosisTypeID,
		SecondaryDiagnosisCode,
		SecondaryDiagnosisTypeID,
		EventDiagnosisCode,
		EventDiagnosisTypeID,
		RowBeginDate,
		RowEndDate,
		AuditID)
	Select Distinct 
		@intJobID,				-- mapJobID
		@intJobRunLogID,		-- mapJobRunLogID
		@intDirectionFlag,		-- mapDirectionFlag
		@intSystemID,			-- mapSystemID
		@intClientID,			-- mapClientID
		NULL,					-- mapRecordType
		NULL,					-- mapActionCode
		NULL,					-- mapErrorCode
		NULL,					-- ClientGroupID
		NULL,					-- ClientKey
		C.ClaimantCustomerID,	-- SubscriberID
		C.ClaimantCustomerID,	-- MemberID
		D.SourceClaimID,
		D.ClaimSourceSystemCode,
		D.ProductCode,
		D.DiagnosisSourceClaimID,
		D.DiagnosisSorceSystemCode,
		D.NavilinkClaimID,
		D.OriginalDiagnosisCode,
		D.OriginalDiagnosisTypeID,
		D.OriginalDiagnosisSystemCode,
		D.OriginalDianosisEffectiveDate,
		D.OriginalDiagnosisStatusCode,
		D.PrimaryDiagnosisCode,
		D.PrimaryDiagnosisTypeID,
		D.SecondaryDiagnosisCode,
		D.SecondaryDiagnosisTypeID,
		D.EventDiagnosisCode,
		D.EventDiagnosisTypeID,
		D.RowBeginDate,
		D.RowEndDate,
		D.AuditID
	From basClaimDiagnosis D
	Inner Join basClaim C
	On	C.ClaimID = D.SourceClaimID
	And	C.mapJobId = D.mapJobId
	Where D.mapJobId = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
Move BAS data into the DataIOIndividualAgreement table
*************************************************************************/
	Set @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement table'

	Insert Into DataIOIndividualAgreement (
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
		AdministrationAreaCode,
		UserCreateID,
		UserUpdateID,
		InvalidReasonCode,
		ClaimantCustomerID,
		IndividualCoverageSelectionDate,
		PolicyAutomatedSystemCode,
		CoverageAutomatedSystemCode,
		IndividualCoverageEffectiveDate,
		PolicyID,
		DivisionID,
		TemporaryInsuranceIndicatorCode,
		AntiSelectionIndicatorCode,
		IndividualCoverageTerminationDate,
		ReportLocationCustomerID,
		ReportLocationInternalSequenceID,
		ReportGroupID,
		PayGroupID,
		CCPBillControlIdentifier,
		CCPSectionNumberIdentifier,
		CCPIndividualAgreementIdentifier,
		CCPPortabilityIndicator,
		D_RNS,
		ExtractDate)
	Select Distinct
		@intJobID,																	-- mapJobID
		@intJobRunLogID,															-- mapJobRunLogID
		@intDirectionFlag,															-- mapDirectionFlag
		@intSystemID,																-- mapSystemID
		@intClientID,																-- mapClientID
		NULL,																		-- mapRecordType
		NULL,																		-- mapActionCode
		NULL,																		-- mapErrorCode
		NULL,																		-- ClientGroupID
		NULL,																		-- ClientKey
		I.ClaimantCustomerID,														-- SubscriberID
		I.ClaimantCustomerID,														-- MemberID
		I.ClaimID,																	-- ClaimID
		I.BeginRowDate,																-- BeginRowDate
		I.EndRowDate,																-- EndRowDate
		I.RowCreateDate,															-- RowCreateDate
		I.AdministrationAreaCode,													-- AdministrationAreaCode
		I.UserCreateID,																-- UserCreateID
		I.UserUpdateID,																-- UserUpdateID
		I.InvalidReasonCode,														-- InvalidReasonCode
		I.ClaimantCustomerID,														-- ClaimantCustomerID
		I.IndividualCoverageSelectionDate,											-- IndividualCoverageSelectionDate
		I.PolicyAutomatedSystemCode,												-- PolicyAutomatedSystemCode
		I.CoverageAutomatedSystemCode,												-- CoverageAutomatedSystemCode
		I.IndividualCoverageEffectiveDate,											-- IndividualCoverageEffectiveDate
		I.PolicyID,																	-- PolicyID
		I.DivisionID,																-- DivisionID
		I.TemporaryInsuranceIndicatorCode,											-- TemporaryInsuranceIndicatorCode
		I.AntiSelectionIndicatorCode,												-- AntiSelectionIndicatorCode
		I.IndividualCoverageTerminationDate,										-- IndividualCoverageTerminationDate
		I.ReportLocationCustomerID,													-- ReportLocationCustomerID
		I.ReportLocationInternalSequenceID,											-- ReportLocationInternalSequenceID
		I.ReportGroupID,															-- ReportGroupID
		I.PayGroupID,																-- PayGroupID
		I.CCPBillControlIdentifier,													-- CCPBillControlIdentifier
		I.CCPSectionNumberIdentifier,												-- CCPSectionNumberIdentifier
		I.CCPIndividualAgreementIdentifier,											-- CCPIndividualAgreementIdentifier
		I.CCPPortabilityIndicator,													-- CCPPortabilityIndicator
		I.D_RNS,																	-- D_RNS
		I.ExtractDate																-- ExtractDate
	From basIndividualAgreement I

	Where	I.mapJobId = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


	/******************************************************************                                                                
	  Build Temp table #t to hold EmployeeID
	  based on the latest TaxpayerID 
	*******************************************************************/    
	Set @varLogMsg = 'Build Temp table #t to hold EmployeeID'   

	SELECT EmployeeID into #t
	FROM (	SELECT *, ROW_NUMBER() OVER (PARTITION BY TaxpayerID ORDER BY LoadRecordCreateTimestamp DESC) as RN 
		FROM tcsIndividualInfo 
		WHERE mapjobid = @intJobID 
		 ) I 
	WHERE I.RN = 1

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************                        
		 Move TCS data into the DataIOTCSDemo table                                                              
	*************************************************************************/                                              
                                       
	Set @varLogMsg = 'Move TCS data into the DataIOTCSDemo table'                 

	INSERT INTO DataIOTCSDemo (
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
		EmployeeTaxpayerID
	) SELECT DISTINCT 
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
	FROM tcsIndividualInfo I
	  INNER JOIN #t t
		ON t.EmployeeID = I.EmployeeID
	WHERE I.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

End Try

Begin Catch
	Select @varSPName = OBJECT_NAME(@@PROCID)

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
 
Exec DBA.StageToDbo 
Go
