
CREATE PROCEDURE stage.sp_dsDataIO_Copy_From_DataIO_FML
			(
				@intClientID			int,
				@intJobID 			int,
				@intJobRunLogID			int,
				@intDataSetID			int
			)


AS


/******************************************************************
Purpose :	This Procedure will handle copying test data sets from the dsDataIO tables into the 
		DataIO tables for the FML data

Inputs  :   	intClientID  		mapEmployersID
		intJobID		mapJobsID
		intJobRunLogID	 	mapJobLoadLogID
		intDataSetID		mapDataSetID which is used to identify the test data set to be copied
	    	mapClientID
		
Returns :   	None

Authors	:	Richard W Collins	2/12/2014
		

History:	New SP documented in QC #189419

Notes:		

DECLARE	@intClientID		int
DECLARE	@intJobID		int
DECLARE	@intJobRunLogID		int
DECLARE	@intDataSetID		int

SET 	@intClientID		= 22043
SET	@intJobID 		= 3330
SET	@intJobRunLogID		= -1
SET	@intDataSetID 		= 1

EXEC sp_dsDataIO_Copy_From_DataIO_FML @intClientID, @intJobID, @intJobRunLogID, @intDataSetID

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@vcRegValue			varchar(255)

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intDataSetID		int

	SET 	@intClientID		= 22043
	SET	@intJobID 		= 3330
	SET	@intJobRunLogID		= -1
	SET	@intDataSetID 		= 1
*/



SET	@varSPName = 'sp_dsDataIO_Copy_From_DataIO_FML'

/***************************************************************

dsDataIOFMLEmployee Copy to DataIOFMLEmployee

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLEmployee Copy'


INSERT INTO DataIOFMLEmployee
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,PartyID
	,EmployerPartyId
	,Prefix
	,Suffix
	,LastName
	,FirstName
	,MiddleName
	,Gender
	,DateOfBirth
	,MaritalStatus
	,TaxPayerID
	,TaxPayerIDType
	,PartyIDLocationCode
	,EmployeeID
	,JobTitle
	,OriginalHireDate
	,HireDate
	,STDCoverageBeginDate
	,EconomicHardshipIndicatorCode
	,SpouseEmployedBySameEmployerIndicator
	,KeyEmployeeIndicator
	,ReportGroupId
	,EarningsTypeCode
	,WeekEarningsAmount
	,CreateDate
	,UpdateDate
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,PartyID
	,EmployerPartyId
	,Prefix
	,Suffix
	,LastName
	,FirstName
	,MiddleName
	,Gender
	,DateOfBirth
	,MaritalStatus
	,TaxPayerID
	,TaxPayerIDType
	,PartyIDLocationCode
	,EmployeeID
	,JobTitle
	,OriginalHireDate
	,HireDate
	,STDCoverageBeginDate
	,EconomicHardshipIndicatorCode
	,SpouseEmployedBySameEmployerIndicator
	,KeyEmployeeIndicator
	,ReportGroupId
	,EarningsTypeCode
	,WeekEarningsAmount
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLEmployee
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

dsDataIOFMLEmployeeAddress Copy to DataIOFMLEmployeeAddress

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLEmployeeAddress Copy'


INSERT INTO DataIOFMLEmployeeAddress
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,PartyID
	,EmployerPartyId
	,AddressSequenceID
	,RevisionID
	,AddressType
	,AddressBeginDate
	,AddressEndDate
	,AddressLine1
	,AddressLine2
	,AddressLine3
	,City
	,Country
	,PostalCode
	,SecondaryJurisdictionCode
	,SecondaryJurisdictionCodeType
	,DefaultIndicatorCode
	,CreateDate
	,UpdateDate
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,PartyID
	,EmployerPartyId
	,AddressSequenceID
	,RevisionID
	,AddressType
	,AddressBeginDate
	,AddressEndDate
	,AddressLine1
	,AddressLine2
	,AddressLine3
	,City
	,Country
	,PostalCode
	,SecondaryJurisdictionCode
	,SecondaryJurisdictionCodeType
	,DefaultIndicatorCode
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLEmployeeAddress
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

dsDataIOFMLEvent Copy to DataIOFMLEvent

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLEvent Copy'


INSERT INTO DataIOFMLEvent
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EmployeePartyID
	,EventID
	,BeginDate
	,EndDate
	,ProjectedEndDate
	,RequestDate
	,LastWorkDate
	,RTWDate
	,RTWDateTypeCode
	,HoursLast12MonthsQuantity
	,OpenLeaveIndicatorCode
	,ClosedReasonCode
	,EmployerApprovedLeaveIndicatorCode
	,ChronicConditionIndicatorCode
	,SicknessAccidentIndicatorCode
	,STDNotificationDate
	,ReasonForLeaveID
	,ReasonForLeaveDetailedID
	,ServiceAgreementID
	,IntakeCompleteTimestamp
	,LeaveApproverName
	,LeaveInitiatorName
	,CreateUserID
	,UpdateUserID
	,CreateDate
	,UpdateDate
	,HistoricIndicatorCode
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EmployeePartyID
	,EventID
	,BeginDate
	,EndDate
	,ProjectedEndDate
	,RequestDate
	,LastWorkDate
	,RTWDate
	,RTWDateTypeCode
	,HoursLast12MonthsQuantity
	,OpenLeaveIndicatorCode
	,ClosedReasonCode
	,EmployerApprovedLeaveIndicatorCode
	,ChronicConditionIndicatorCode
	,SicknessAccidentIndicatorCode
	,STDNotificationDate
	,ReasonForLeaveID
	,ReasonForLeaveDetailedID
	,ServiceAgreementID
	,IntakeCompleteTimestamp
	,LeaveApproverName
	,LeaveInitiatorName
	,CreateUserID
	,UpdateUserID
	,CreateDate
	,UpdateDate
	,HistoricIndicatorCode
FROM dsDataIOFMLEvent
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/***************************************************************

dsDataIOFMLEventProtectionEligibility Copy to DataIOFMLEventProtectionEligibility

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLEventProtectionEligibility Copy'


INSERT INTO DataIOFMLEventProtectionEligibility
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,EligibilityReasonCode
	,EligibilityReasonOtherText
	,EligibilityIndicatorCode
	,SituationID
	,ProtectionTypeID
	,CreateDate
	,UpdateDate
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,EligibilityReasonCode
	,EligibilityReasonOtherText
	,EligibilityIndicatorCode
	,SituationID
	,ProtectionTypeID
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLEventProtectionEligibility
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

dsDataIOFMLEventSTDClaim Copy to DataIOFMLEventSTDClaim

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLEventSTDClaim Copy'


INSERT INTO DataIOFMLEventSTDClaim
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,ClaimID
	,ClaimSystemCode
	,CreateDate
	,UpdateDate
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,ClaimID
	,ClaimSystemCode
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLEventSTDClaim
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/***************************************************************

dsDataIOFMLEventSTDClaim Copy to DataIOFMLEventSTDClaim

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLEventSTDClaim Copy'


INSERT INTO DataIOFMLEventSTDClaim
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,ClaimID
	,ClaimSystemCode
	,CreateDate
	,UpdateDate
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,ClaimID
	,ClaimSystemCode
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLEventSTDClaim
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/***************************************************************

dsDataIOFMLEventWorkSchedule Copy to DataIOFMLEventWorkSchedule

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLEventWorkSchedule Copy'


INSERT INTO DataIOFMLEventWorkSchedule
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,WorkScheduleID
	,BeginDate
	,EndDate
	,AverageDaysWorkedPerWeekQuantity
	,AverageHoursWorkedPerWeekQuantity
	,MondayScheduledWorkdayIndicator
	,TuesdayScheduledWorkdayIndicator
	,WednesdayScheduledWorkdayIndicator
	,ThursdayScheduledWorkdayIndicator
	,FridayScheduledWorkdayIndicator
	,SaturdayScheduledWorkdayIndicator
	,SundayScheduledWorkdayIndicator
	,WorkScheduleVariesIndicatorCode
	,CreateDate
	,UpdateDate
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,WorkScheduleID
	,BeginDate
	,EndDate
	,AverageDaysWorkedPerWeekQuantity
	,AverageHoursWorkedPerWeekQuantity
	,MondayScheduledWorkdayIndicator
	,TuesdayScheduledWorkdayIndicator
	,WednesdayScheduledWorkdayIndicator
	,ThursdayScheduledWorkdayIndicator
	,FridayScheduledWorkdayIndicator
	,SaturdayScheduledWorkdayIndicator
	,SundayScheduledWorkdayIndicator
	,WorkScheduleVariesIndicatorCode
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLEventWorkSchedule
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/***************************************************************

dsDataIOFMLLeave Copy to DataIOFMLLeave

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLLeave Copy'


INSERT INTO DataIOFMLLeave
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,PeriodID
	,PhaseID
	,ClassificationID
	,WorkScheduleID
	,EventID
	,BeginDate
	,EndDate
	,RequestDate
	,PeriodTypeCode
	,CancelledIndicatorCode
	,HoursPerWeekScheduledOffQuantity
	,CreateDate
	,UpdateDate
	,CurrentStatus
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,PeriodID
	,PhaseID
	,ClassificationID
	,WorkScheduleID
	,EventID
	,BeginDate
	,EndDate
	,RequestDate
	,PeriodTypeCode
	,CancelledIndicatorCode
	,HoursPerWeekScheduledOffQuantity
	,CreateDate
	,UpdateDate
	,CurrentStatus
FROM dsDataIOFMLLeave
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

dsDataIOFMLLeaveIntermittentAbsence Copy to DataIOFMLLeaveIntermittentAbsence

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLLeaveIntermittentAbsence Copy'


INSERT INTO DataIOFMLLeaveIntermittentAbsence
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,IntermittentAbsenceID
	,EventID
	,PeriodID
	,BeginDate
	,EndDate
	,ReportDate
	,HoursAbsentQuantity
	,CreateDate
	,UpdateDate
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,IntermittentAbsenceID
	,EventID
	,PeriodID
	,BeginDate
	,EndDate
	,ReportDate
	,HoursAbsentQuantity
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLLeaveIntermittentAbsence
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/***************************************************************

dsDataIOFMLLeaveProtectionStatus Copy to DataIOFMLLeaveProtectionStatus

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLLeaveProtectionStatus Copy'


INSERT INTO DataIOFMLLeaveProtectionStatus
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,PeriodID
	,ProtectionTypeID
	,ProtectionStatusID
	,ProtectionStatusDescription
	,ProtectionStatusReasonID
	,DaysProtectionAvailable
	,HoursProtectionAvailable
	,MinutesProtectionAvailable
	,WeeksProtectionAvailable
	,DaysProtectionTaken
	,HoursProtectionTaken
	,MinutesProtectionTaken
	,WeeksProtectionTaken
	,CreateDate
	,UpdateDate
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EventID
	,PeriodID
	,ProtectionTypeID
	,ProtectionStatusID
	,ProtectionStatusDescription
	,ProtectionStatusReasonID
	,DaysProtectionAvailable
	,HoursProtectionAvailable
	,MinutesProtectionAvailable
	,WeeksProtectionAvailable
	,DaysProtectionTaken
	,HoursProtectionTaken
	,MinutesProtectionTaken
	,WeeksProtectionTaken
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLLeaveProtectionStatus
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

dsDataIOFMLPolicyHolderReportGroup Copy to DataIOFMLPolicyHolderReportGroup

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLPolicyHolderReportGroup Copy'


INSERT INTO DataIOFMLPolicyHolderReportGroup
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EmployeePartyID
	,ReportGroupId
	,BeginDate
	,EndDate
	,LongName
	,ShortName
	,CreateDate
	,UpdateDate
	,EmployerPartyID
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,EmployeePartyID
	,ReportGroupId
	,BeginDate
	,EndDate
	,LongName
	,ShortName
	,CreateDate
	,UpdateDate
	,EmployerPartyID
FROM dsDataIOFMLPolicyHolderReportGroup
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

dsDataIOFMLRefLeaveClassification Copy to DataIOFMLRefLeaveClassification

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLRefLeaveClassification Copy'


INSERT INTO DataIOFMLRefLeaveClassification
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ClassificationID
	,ShortDescription
	,LongDescription
	,FMLACoverageIndicatorCode
	,OtherCoverageIndicatorCode
	,STDCoverageIndicatorCode
	,StatusProtectionsIndicatorCode
	,WorkersCompensationIndicatorCode
	,MaintainedByMethodCode
	,ActiveIndicatorCode
	,CreateRecordUserId
	,UpdateRecordUserId
	,CreateDate
	,UpdateDate
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ClassificationID
	,ShortDescription
	,LongDescription
	,FMLACoverageIndicatorCode
	,OtherCoverageIndicatorCode
	,STDCoverageIndicatorCode
	,StatusProtectionsIndicatorCode
	,WorkersCompensationIndicatorCode
	,MaintainedByMethodCode
	,ActiveIndicatorCode
	,CreateRecordUserId
	,UpdateRecordUserId
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLRefLeaveClassification
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/***************************************************************

dsDataIOFMLRefLeaveProtectionType Copy to DataIOFMLRefLeaveProtectionType

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLRefLeaveProtectionType Copy'


INSERT INTO DataIOFMLRefLeaveProtectionType
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ProtectionTypeID
	,PartyId
	,SituationId
	,FMLAConcurrentIndicatorCode
	,SecondaryJurisdictionCode
	,EntitlementModeCode
	,FrequencyModeCode
	,ProtectionJurisdictionTypeCode
	,EntitlementDaysQuantity
	,ProtectionEntitlementFrequencyQuantity
	,ShortDescription
	,LongDescription
	,Comment
	,ActiveIndicatorCode
	,CreateRecordUserId
	,UpdateRecordUserId
	,CreateDate
	,UpdateDate
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ProtectionTypeID
	,PartyId
	,SituationId
	,FMLAConcurrentIndicatorCode
	,SecondaryJurisdictionCode
	,EntitlementModeCode
	,FrequencyModeCode
	,ProtectionJurisdictionTypeCode
	,EntitlementDaysQuantity
	,ProtectionEntitlementFrequencyQuantity
	,ShortDescription
	,LongDescription
	,Comment
	,ActiveIndicatorCode
	,CreateRecordUserId
	,UpdateRecordUserId
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLRefLeaveProtectionType
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

dsDataIOFMLRefProtectionStatusReason Copy to DataIOFMLRefProtectionStatusReason

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLRefProtectionStatusReason Copy'


INSERT INTO DataIOFMLRefProtectionStatusReason
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ID
	,StatusID
	,ShortDescription
	,LongDescription
	,CreateDate
	,UpdateDate
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ID
	,StatusID
	,ShortDescription
	,LongDescription
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLRefProtectionStatusReason
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/***************************************************************

dsDataIOFMLRefReasonForLeave Copy to DataIOFMLRefReasonForLeave

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLRefReasonForLeave Copy'


INSERT INTO DataIOFMLRefReasonForLeave
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ID
	,CategoryID
	,CategoryDescription
	,ShortDescription
	,LongDescription
	,ReportDescription
	,LeavePhaseRequired
	,CreateDate
	,UpdateDate
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ID
	,CategoryID
	,CategoryDescription
	,ShortDescription
	,LongDescription
	,ReportDescription
	,LeavePhaseRequired
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLRefReasonForLeave
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg




/***************************************************************

dsDataIOFMLRefReasonForLeaveDetailed Copy to DataIOFMLRefReasonForLeaveDetailed

***************************************************************/
SET 	@varLogMsg = 'dsDataIOFMLRefReasonForLeaveDetailed Copy'


INSERT INTO DataIOFMLRefReasonForLeaveDetailed
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ID
	,ReasonForLeaveID
	,ShortDescription
	,LongDescription
	,CreateDate
	,UpdateDate
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ID
	,ReasonForLeaveID
	,ShortDescription
	,LongDescription
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLRefReasonForLeaveDetailed
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

dsDataIOFMLActionHistory Copy to DataIOFMLActionHistory

***************************************************************/
SET 	@varLogMsg = 'dDataIOFMLActionHistory Copy'


INSERT INTO DataIOFMLActionHistory
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ActionID
	,LeaveActionID
	,EventID
	,PeriodID
	,MediaID
	,UserID
	,EffectiveDate
	,GeneratedMethodCode
	,CreateDate
	,UpdateDate
)
SELECT
	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,ActionID
	,LeaveActionID
	,EventID
	,PeriodID
	,MediaID
	,UserID
	,EffectiveDate
	,GeneratedMethodCode
	,CreateDate
	,UpdateDate
FROM dsDataIOFMLActionHistory
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg




RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error copying dsDataIOFMLEmployee to DataIOFMLEmployee'
		END
		
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO