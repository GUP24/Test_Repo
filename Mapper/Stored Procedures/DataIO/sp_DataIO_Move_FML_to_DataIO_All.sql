Create Procedure stage.sp_DataIO_Move_FML_to_DataIO_All
       (
        @intClientID  int,
        @intJobID    int,
        @intSystemID  int,
        @intDirectionFlag int
       )


AS


/******************************************************************
Purpose : This Proc will populate all of the DataIOFML tables with FML data
          from the FML tables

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
	  	DataIOFMLRefLeaveClassification
	  	DataIOFMLRefLeaveProtectionType
	  	DataIOFMLRefProtectionStatusReason
	  	DataIOFMLRefReasonForLeave
		DataIOFMLRefReasonForLeaveDetailed

Inputs  :  mapClientID
   	   mapJobID
   	   mapSystemID
           mapDirectionFlag

Returns :  None

Authors :  Richard W Collins		1/30/2014
           QC #188782

			Larry Huse 3/2/16 - QC 205126 - Query changes to improve performance.										
										
History:

Notes:

*******************************************************************/

DECLARE @intError   int
DECLARE @varMessage   varchar(2000)
DECLARE @varSPName   varchar(100)
DECLARE @varLogMsg   varchar(255)
DECLARE @varDWGroupID  varchar(20)
DECLARE @varClientGroupID varchar(20)

DECLARE @intJobRunLogID  int
DECLARE @vcRegValue   			varchar(255)


DECLARE @dteCurrentDate 		varchar(10)

DECLARE @dteRunDate    			datetime
DECLARE @dteReportingPeriodStart    	datetime
DECLARE @dteReportingPeriodEnd 		datetime


/*

 DECLARE @intJobID   		int
 DECLARE @intClientID  		int
 DECLARE @intSystemID  		int
 DECLARE @intDirectionFlag 	int

 SET  @intJobID   		= 1450
 SET  @intClientID  		= 7001
 SET  @intSystemID   		= 7
 SET  @intDirectionFlag 	= 0

*/


Set @varSPName = OBJECT_NAME(@@PROCID)



BEGIN TRY

/******************************************************************
  Set Run Date
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'JobRunDate',
       @vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
 SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)
END
ELSE
BEGIN
 SET @dteRunDate = CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@dteRunDate As VarChar(11))
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************
  Get Pay Periods
*******************************************************************/

SET @dteReportingPeriodEnd =@dteRunDate


/******************************************************************
  Get JobRunLogID
*******************************************************************/
SET @varLogMsg = 'Get JobRunLogID'

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'CurrentJobRunLogID',
       @vcRegValue OUTPUT

SET  @intJobRunLogID = @vcRegValue

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intJobRunLogID As VarChar(11))
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/*************************************************************************
	 Move FML data into the DataIOFMLEvent table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLEvent table'

	INSERT INTO
	 DataIOFMLEvent
	(
	 [mapJobID]
	   ,[mapJobRunLogID]
	   ,[mapDirectionFlag]
	   ,[mapSystemID]
	   ,[mapClientID]
	   ,[mapRecordType]
	   ,[mapActionCode]
	   ,[mapErrorCode]
	   ,[EmployeePartyID]
	   ,[EventID]
	   ,[BeginDate]
	   ,[EndDate]
	   ,[ProjectedEndDate]
	   ,[RequestDate]
	   ,[LastWorkDate]
	   ,[RTWDate]
	   ,[RTWDateTypeCode]
	   ,[HoursLast12MonthsQuantity]
	   ,[OpenLeaveIndicatorCode]
	   ,[ClosedReasonCode]
	   ,[EmployerApprovedLeaveIndicatorCode]
	   ,[ChronicConditionIndicatorCode]
	   ,[SicknessAccidentIndicatorCode]
	   ,[STDNotificationDate]
	   ,[ReasonForLeaveID]
	   ,[ReasonForLeaveDetailedID]
	   ,[ServiceAgreementID]
	   ,[LeaveApproverName]
	   ,[LeaveInitiatorName]
	   ,[IntakeCompleteTimestamp]
		,[ShortLeaveDescription]
		,[LeaveDescription]
	   ,[CreateUserID]
	   ,[UpdateUserID]
	   ,[CreateDate]
	   ,[UpdateDate]
	   ,[RTWType]
	   ,[ActualDeliveryDate]
	   ,[ActualPlacementDate]
	   ,[CompleteClosedReasonCode]

	)
	SELECT
	  @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,EV.[FMLEmployee_PartyID]
	 ,EV.[EventID]
	 ,EV.[BeginDate]
	 ,EV.[EndDate]
	 ,EV.[ProjectedEndDate]
	 ,EV.[RequestDate]
	 ,EV.[LastWorkDate]
	 ,EV.[RTWDate]
	 ,EV.[RTWDateTypeCode]
	 ,EV.[HoursLast12MonthsQuantity]
	 ,EV.[OpenLeaveIndicatorCode]
	 ,EV.[ClosedReasonCode]
	 ,EV.[EmployerApprovedLeaveIndicatorCode]
	 ,EV.[ChronicConditionIndicatorCode]
	 ,EV.[SicknessAccidentIndicatorCode]
	 ,EV.[STDNotificationDate]
	 ,EV.[FMLRefReasonForLeave_ID]
	 ,EV.[FMLRefReasonForLeaveDescription_ID]
	 ,EV.[ServiceAgreementID]
	 ,EV.[LeaveApproverName]
	 ,EV.[LeaveInitiatorName]
	 ,EV.[IntakeCompleteTimestamp]
	 ,EV.[ShortLeaveDescription]
	 ,EV.[LeaveDescription]
	 ,EV.[CreateUserID]
	 ,EV.[UpdateUserID]
	 ,EV.[CreateDate]
	 ,EV.[UpdateDate]
	 ,EV.[RTWType]
	 ,EV.[ActualDeliveryDate]
	 ,EV.[ActualPlacementDate]
	 ,EV.[CompleteClosedReasonCode]
	FROM
	 [FMLEvent] EV
	WHERE
	 EV.mapJobID = @intJobID
	AND
	 EV.mapJobRunDate=@dteRunDate


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 	Move FML data into the DataIOFMLEventSTDClaim table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLEventSTDClaim table'

	INSERT INTO
	 DataIOFMLEventSTDClaim
	(
	  [mapJobID]
	 ,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[EventID]
	 ,[ClaimID]
	 ,[ClaimSystemCode]
	 ,[CreateDate]
	 ,[UpdateDate]

	)
	SELECT
	 @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,EVSTD.[FMLEvent_EventID]
	 ,EVSTD.[ClaimID]
	 ,EVSTD.[ClaimSystemCode]
	 ,EVSTD.[CreateDate]
	 ,EVSTD.[UpdateDate]
	FROM
	 FMLEventSTDClaim EVSTD
	WHERE
	 EVSTD.mapJobID = @intJobID
	AND
	 EVSTD.mapJobRunDate=@dteRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	/* lsh 3/2/16 - QC 205126 - Moved this insert into DataIOFMLLeaveProtectionStatus earlier in the process
	so that it will be available for the #Latest temp table insertion below.  */

/*************************************************************************
 	Move FML data into the DataIOFMLLeaveProtectionStatus table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLEventPeriodProtectionStatus table'

	INSERT INTO
	 DataIOFMLLeaveProtectionStatus
	(
	  [mapJobID]
	 ,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[EventID]
	 ,[PeriodID]
	 ,[ProtectionTypeID]
	 ,[ProtectionStatusID]
	 ,[ProtectionStatusDescription]
	 ,[ProtectionStatusReasonID]
	 ,[DaysProtectionAvailable]
	 ,[HoursProtectionAvailable]
	 ,[MinutesProtectionAvailable]
	 ,[WeeksProtectionAvailable]
	 ,[DaysProtectionTaken]
	 ,[HoursProtectionTaken]
	 ,[MinutesProtectionTaken]
	 ,[WeeksProtectionTaken]
	 ,[CreateDate]
	 ,[UpdateDate]
	)
	SELECT
	  @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,EPPS.[FMLEvent_EventID]
	 ,EPPS.[FMLEventLeavePeriod_PeriodID]
	 ,EPPS.[ProtectionTypeID]
	 ,EPPS.[ProtectionStatusID]
	 ,EPPS.[ProtectionStatusDescription]
	 ,EPPS.[FLMRefProtectionStatusReason_ID]
	 ,EPPS.[DaysProtectionAvailable]
	 ,EPPS.[HoursProtectionAvailable]
	 ,EPPS.[MinutesProtectionAvailable]
	 ,EPPS.[WeeksProtectionAvailable]
	 ,EPPS.[DaysProtectionTaken]
	 ,EPPS.[HoursProtectionTaken]
	 ,EPPS.[MinutesProtectionTaken]
	 ,EPPS.[WeeksProtectionTaken]
	 ,EPPS.[CreateDate]
	 ,EPPS.[UpdateDate]
	FROM
	 FMLEventLeavePeriodProtectionStatus EPPS
	WHERE
	 EPPS.mapJobID = @intJobID
	AND
	 EPPS.mapJobRunDate=@dteRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/**************************************************************************
	Update the Leave Status based on the Protection Status
*************************************************************************/

SET  @varLogMsg = ' Calculate the latest Protection Status '


	create table #Latest
	(
		EventID		int ,
		Period		int ,
		OCIStatus	varchar(20) ,
		Priority	int
	)

	insert into #Latest
	SELECT   LPS.EventID AS Eventid, LPS.PeriodID AS PERIOD,OCIStatus AS OCIStatus, row_number() OVER (PARTITION BY LPS.EventID, LPS.PeriodID ORDER BY [Priority]) AS Priority
 	FROM DataIOFMLLeaveProtectionStatus LPS
 		INNER JOIN FMLOCIRefLeaveStatus REF ON REF.[FMLLeaveProtectionStatusID] = LPS.ProtectionStatusID
 	WHERE LPS.mapJobID    = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	create index ix_Latest on #Latest (EventID, Period)

  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


	/* lsh 3/2/16 - QC 205126 - Added a join to the #Latest table to be able to populate the current
	status field in this initial insert, as opposed to doing an update statement previously.  */


/*************************************************************************
 	Move FML data into the DataIOFMLLeave table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLLeave table'

	INSERT INTO
	 DataIOFMLLeave
	(
	  [mapJobID]
	,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[PeriodID]
	 ,[PhaseID]
	 ,[ClassificationID]
	 ,[WorkScheduleID]
	 ,[EventID]
	 ,[BeginDate]
	 ,[EndDate]
	 ,[RequestDate]
	 ,[PeriodTypeCode]
	 ,[PeriodType]
	 ,[CancelledIndicatorCode]
	 ,[HoursPerWeekScheduledOffQuantity]
	 ,[CreateDate]
	 ,[UpdateDate]
	 ,[CurrentStatus]
	)
	SELECT
	  @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,EP.[PeriodID]
	 ,EP.[PhaseID]
	 ,EP.FMLRefLeavePeriodClassification_ClassificationID
	 ,EP.[WorkScheduleID]
	 ,EP.[FMLEvent_EventID]
	 ,EP.[BeginDate]
	 ,EP.[EndDate]
	 ,EP.[RequestDate]
	 ,EP.[PeriodTypeCode]
	 ,EP.[PeriodType]
	 ,EP.[CancelledIndicatorCode]
	 ,EP.[HoursPerWeekScheduledOffQuantity]
	 ,EP.[CreateDate]
	 ,EP.[UpdateDate]
	 ,ISNULL(#Latest.OCIStatus,'Pending')
	FROM
	 [FMLEventLeavePeriod] EP
		left join #Latest
			on    #Latest.Priority=1
        		AND 	#Latest.EventId=EP.FMLEvent_EventID
        		AND 	#Latest.PERIOD=EP.PeriodId
	WHERE
	 EP.mapJobID = @intJobID
	AND
	 EP.mapJobRunDate=@dteRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	Move FML data into the DataIOFMLEventProtectionEligibility table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLEventProtectionEligibility table'

	INSERT INTO
	 DataIOFMLEventProtectionEligibility
	(
	  [mapJobID]
	 ,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[EventID]
	 ,[EligibilityReasonCode]
	 ,[EligibilityReasonOtherText]
	 ,[EligibilityIndicatorCode]
	 ,[SituationID]
	 ,[ProtectionTypeID]
	 ,[CreateDate]
	 ,[UpdateDate]
	)
	SELECT
	  @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,EPE.[FMLEvent_EventID]
	 ,EPE.[EligibilityReasonCode]
	 ,EPE.[EligibilityReasonOtherText]
	 ,EPE.[EligibilityIndicatorCode]
	 ,EPE.[SituationID]
	 ,EPE.[ProtectionTypeID]
	 ,EPE.[CreateDate]
	 ,EPE.[UpdateDate]
	FROM
	 FMLEventProtectionEligibility    EPE
	WHERE
	 EPE.mapJobID = @intJobID
	AND
	 EPE.mapJobRunDate=@dteRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	 Move FML data into the DataIOFMLEventWorkSchedule table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLEventWorkSchedule table'

	INSERT INTO
	 DataIOFMLEventWorkSchedule
	(
	  [mapJobID]
	 ,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[WorkScheduleID]
	 ,[EventID]
	 ,[BeginDate]
	 ,[EndDate]
	 ,[AverageDaysWorkedPerWeekQuantity]
	 ,[AverageHoursWorkedPerWeekQuantity]
	 ,[MondayScheduledWorkdayIndicator]
	 ,[TuesdayScheduledWorkdayIndicator]
	 ,[WednesdayScheduledWorkdayIndicator]
	 ,[ThursdayScheduledWorkdayIndicator]
	 ,[FridayScheduledWorkdayIndicator]
	 ,[SaturdayScheduledWorkdayIndicator]
	 ,[SundayScheduledWorkdayIndicator]
	 ,[WorkScheduleVariesIndicatorCode]
	 ,[CreateDate]
	 ,[UpdateDate]
		   )
	SELECT
	  @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,EWS.[WorkScheduleID]
	 ,EWS.[FMLEvent_EventID]
	 ,EWS.[BeginDate]
	 ,EWS.[EndDate]
	 ,EWS.[AverageDaysWorkedPerWeekQuantity]
	 ,EWS.[AverageHoursWorkedPerWeekQuantity]
	 ,EWS.[MondayScheduledWorkdayIndicator]
	 ,EWS.[TuesdayScheduledWorkdayIndicator]
	 ,EWS.[WednesdayScheduledWorkdayIndicator]
	 ,EWS.[ThursdayScheduledWorkdayIndicator]
	 ,EWS.[FridayScheduledWorkdayIndicator]
	 ,EWS.[SaturdayScheduledWorkdayIndicator]
	 ,EWS.[SundayScheduledWorkdayIndicator]
	 ,EWS.[WorkScheduleVariesIndicatorCode]
	 ,EWS.[CreateDate]
	 ,EWS.[UpdateDate]
	FROM
	 FMLEventWorkSchedule    EWS
	WHERE
	 EWS.mapJobID = @intJobID
	AND
	 EWS.mapJobRunDate=@dteRunDate



	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	/* lsh 3/2/16 - QC 205126 - Moved this insert statement earlier in the process and so it is not needed here.  */

/*************************************************************************
 	Move FML data into the DataIOFMLLeaveProtectionStatus table
*************************************************************************/

	--SET  @varLogMsg = 'Move FML data into the DataIOFMLEventPeriodProtectionStatus table'

	--INSERT INTO
	-- DataIOFMLLeaveProtectionStatus
	--(
	--  [mapJobID]
	-- ,[mapJobRunLogID]
	-- ,[mapDirectionFlag]
	-- ,[mapSystemID]
	-- ,[mapClientID]
	-- ,[mapRecordType]
	-- ,[mapActionCode]
	-- ,[mapErrorCode]
	-- ,[EventID]
	-- ,[PeriodID]
	-- ,[ProtectionTypeID]
	-- ,[ProtectionStatusID]
	-- ,[ProtectionStatusDescription]
	-- ,[ProtectionStatusReasonID]
	-- ,[DaysProtectionAvailable]
	-- ,[HoursProtectionAvailable]
	-- ,[MinutesProtectionAvailable]
	-- ,[WeeksProtectionAvailable]
	-- ,[DaysProtectionTaken]
	-- ,[HoursProtectionTaken]
	-- ,[MinutesProtectionTaken]
	-- ,[WeeksProtectionTaken]
	-- ,[CreateDate]
	-- ,[UpdateDate]
	--)
	--SELECT
	--  @intJobID
	-- ,@intJobRunLogID
	-- ,@intDirectionFlag
	-- ,@intSystemID
	-- ,@intClientID
	-- ,NULL
	-- ,NULL
	-- ,NULL
	-- ,EPPS.[FMLEvent_EventID]
	-- ,EPPS.[FMLEventLeavePeriod_PeriodID]
	-- ,EPPS.[ProtectionTypeID]
	-- ,EPPS.[ProtectionStatusID]
	-- ,EPPS.[ProtectionStatusDescription]
	-- ,EPPS.[FLMRefProtectionStatusReason_ID]
	-- ,EPPS.[DaysProtectionAvailable]
	-- ,EPPS.[HoursProtectionAvailable]
	-- ,EPPS.[MinutesProtectionAvailable]
	-- ,EPPS.[WeeksProtectionAvailable]
	-- ,EPPS.[DaysProtectionTaken]
	-- ,EPPS.[HoursProtectionTaken]
	-- ,EPPS.[MinutesProtectionTaken]
	-- ,EPPS.[WeeksProtectionTaken]
	-- ,EPPS.[CreateDate]
	-- ,EPPS.[UpdateDate]
	--FROM
	-- FMLEventLeavePeriodProtectionStatus EPPS
	--WHERE
	-- EPPS.mapJobID = @intJobID
	--AND
	-- EPPS.mapJobRunDate=@dteRunDate

	--Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 	Move FML data into the DataIOFMLLeaveIntermittentAbsence table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLLeaveIntermittentAbsence table'

	INSERT INTO
	 DataIOFMLLeaveIntermittentAbsence
	(
	  [mapJobID]
	 ,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[IntermittentAbsenceID]
	 ,[EventID]
	 ,[PeriodID]
	 ,[BeginDate]
	 ,[EndDate]
	 ,[ReportDate]
	 ,[HoursAbsentQuantity]
	 ,[CreateDate]
	 ,[UpdateDate]
	)
	SELECT
	  @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,EPIM.[IntermittentAbsenceID]
	 ,EPIM.[FMLEvent_EventID]
	 ,EPIM.[FMLEventLeavePeriod_PeriodID]
	 ,EPIM.[BeginDate]
	 ,EPIM.[EndDate]
	 ,EPIM.[ReportDate]
	 ,EPIM.[HoursAbsentQuantity]
	 ,EPIM.[CreateDate]
	 ,EPIM.[UpdateDate]
	FROM
	 FMLEventLeavePeriodIntermittentAbsence EPIM
	WHERE
	 EPIM.mapJobID = @intJobID
	 AND
	 EPIM.mapJobRunDate=@dteRunDate


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 	Move FML data into the DataIOFMLRefProtectionStatusReason table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLRefProtectionStatusReason table'

	INSERT INTO
	DataIOFMLRefProtectionStatusReason
	(
	  [mapJobID]
	 ,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[ID]
	 ,[StatusID]
	 ,[ShortDescription]
	 ,[LongDescription]
	 ,[CreateDate]
	 ,[UpdateDate]
	)
	SELECT
	 @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,REFPS.[ID]
	 ,REFPS.[StatusID]
	 ,REFPS.[ShortDescription]
	 ,REFPS.[LongDescription]
	 ,REFPS.[CreateDate]
	 ,REFPS.[UpdateDate]
	FROM
	 FMLRefProtectionStatusReason REFPS
	WHERE
	 REFPS.mapJobID = @intJobID
	 AND
	 REFPS.mapJobRunDate=@dteRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 	Move FML data into the DataIOFMLRefReasonForLeave table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLRefReasonForLeave table'

	INSERT INTO
	 DataIOFMLRefReasonForLeave
	(
	 [mapJobID]
	,[mapJobRunLogID]
	,[mapDirectionFlag]
	,[mapSystemID]
	,[mapClientID]
	,[mapRecordType]
	,[mapActionCode]
	,[mapErrorCode]
	,[ID]
	,[CategoryID]
	,[CategoryDescription]
	,[ShortDescription]
	,[LongDescription]
	,[ReportDescription]
	,[LeavePhaseRequired]
	,[CreateDate]
	,[UpdateDate]

	)

	SELECT
	 @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,REFRL.[ID]
	 ,REFRL.[CategoryID]
	 ,REFRL.[CategoryDescription]
	 ,REFRL.[ShortDescription]
	 ,REFRL.[LongDescription]
	 ,REFRL.[ReportDescription]
	 ,REFRL.[LeavePhaseRequired]
	 ,REFRL.[CreateDate]
	 ,REFRL.[UpdateDate]

	FROM
	 FMLRefReasonForLeave REFRL
	WHERE
	 REFRL.mapJobID = @intJobID
	 AND
	 REFRL.mapJobRunDate=@dteRunDate



	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 	Move FML data into the DataIOFMLRefReasonForLeaveDetailed table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLRefReasonForLeaveDetailed table'

	INSERT INTO
	 DataIOFMLRefReasonForLeaveDetailed
	(
	 [mapJobID]
	 ,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[ID]
	 ,[ReasonForLeaveID]
	 ,[ShortDescription]
	 ,[LongDescription]
	 ,[CreateDate]
	 ,[UpdateDate]
	)
	SELECT
	 @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,REFRLD.[ID]
	 ,REFRLD.[FMLRefReasonForLeave_ID]
	 ,REFRLD.[ShortDescription]
	 ,REFRLD.[LongDescription]
	 ,REFRLD.[CreateDate]
	 ,REFRLD.[UpdateDate]
	FROM
	 FMLRefReasonForLeaveDetailed REFRLD
	WHERE
	 REFRLD.mapJobID = @intJobID
	 AND
	 REFRLD.mapJobRunDate=@dteRunDate


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 	Move FML data into the DataIOFMLRefLeavePeriodClassification table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLRefLeaveClassification table'

	INSERT INTO
	 DataIOFMLRefLeaveClassification
	(
	  [mapJobID]
	 ,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[ClassificationID]
	 ,[ShortDescription]
	 ,[LongDescription]
	 ,[FMLACoverageIndicatorCode]
	 ,[OtherCoverageIndicatorCode]
	 ,[STDCoverageIndicatorCode]
	 ,[StatusProtectionsIndicatorCode]
	 ,[WorkersCompensationIndicatorCode]
	 ,[MaintainedByMethodCode]
	 ,[ActiveIndicatorCode]
	 ,[CreateRecordUserId]
	 ,[UpdateRecordUserId]
	 ,[CreateDate]
	 ,[UpdateDate]


	)

	SELECT
	  @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,REFCLS.[ClassificationID]
	 ,REFCLS.[ShortDescription]
	 ,REFCLS.[LongDescription]
	 ,REFCLS.[FMLACoverageIndicatorCode]
	 ,REFCLS.[OtherCoverageIndicatorCode]
	 ,REFCLS.[STDCoverageIndicatorCode]
	 ,REFCLS.[StatusProtectionsIndicatorCode]
	 ,REFCLS.[WorkersCompensationIndicatorCode]
	 ,REFCLS.[MaintainedByMethodCode]
	 ,REFCLS.[ActiveIndicatorCode]
	 ,REFCLS.[CreateRecordUserId]
	 ,REFCLS.[UpdateRecordUserId]
	 ,REFCLS.[CreateDate]
	 ,REFCLS.[UpdateDate]
	FROM
	 FMLRefLeavePeriodClassification  REFCLS
	WHERE
	 REFCLS.mapJobID = @intJobID
	 AND
	 REFCLS.mapJobRunDate=@dteRunDate


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
 	Move FML data into the DataIOFMLEmployee table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLEmployee table'

	INSERT INTO
	 DataIOFMLEmployee
	(
	[mapJobID]
	,[mapJobRunLogID]
	,[mapDirectionFlag]
	,[mapSystemID]
	,[mapClientID]
	,[mapRecordType]
	,[mapActionCode]
	,[mapErrorCode]
	,[PartyID]
	,[EmployerPartyId]
	,[Prefix]
	,[Suffix]
	,[LastName]
	,[FirstName]
	,[MiddleName]
	,[Gender]
	,[DateOfBirth]
	,[MaritalStatus]
	,[TaxPayerID]
	,[TaxPayerIDType]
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
	,[UpdateDate]
	)
	SELECT  DISTINCT
	 @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,IND.[PartyID]
	 ,IND.[EmployerPartyId]
	 ,IND.[Prefix]
	 ,IND.[Suffix]
	 ,IND.[LastName]
	 ,IND.[FirstName]
	 ,IND.[MiddleName]
	 ,IND.[Gender]
	 ,IND.[DateOfBirth]
	 ,IND.[MaritalStatus]
	 ,TX.TaxPayerID
	 ,TX.TaxPayerIDType
	 ,EMP.[PartyIDLocationCode]
	 ,EMP.[EmployeeID]
	 ,EMP.[JobTitle]
	 ,EMP.[OriginalHireDate]
	 ,EMP.[HireDate]
	 ,EMP.[STDCoverageBeginDate]
	 ,EMP.[EconomicHardshipIndicatorCode]
	 ,EMP.[SpouseEmployedBySameEmployerIndicator]
	 ,EMP.[KeyEmployeeIndicator]
	 ,EMP.[ReportGroupId]
	 ,EMP.[EarningsTypeCode]
	 ,EMP.[WeekEarningsAmount]
	 ,IND.[CreateDate]
	 ,IND.[UpdateDate]
	FROM
	 FMLEmployeeIndividual IND
	LEFT JOIN
	 FMLEmployeeTaxPayer TX ON IND.PartyID = TX.PartyId AND IND.mapJobID=TX.mapJobID  AND TX.mapJobRunDate=@dteRunDate  AND IND.EmployerPartyId=TX.EmployerPartyId
	LEFT JOIN
	 FMLEmployeeEmploymentInfo EMP ON IND.PartyID = EMP.PartyId AND IND.mapJobID=EMP.mapJobID  AND EMP.mapJobRunDate=@dteRunDate   AND IND.EmployerPartyId=EMP.EmployerPartyId
	WHERE
	 IND.mapJobID = @intJobID   AND   IND.mapJobRunDate=@dteRunDate



	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR




/*************************************************************************
 	Move FML data into the DataIOFMLActionHistory table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLActionHistory table'

	INSERT INTO
	 DataIOFMLActionHistory
	(
	  [mapJobID]
	 ,[mapJobRunLogID]
	 ,[mapDirectionFlag]
	 ,[mapSystemID]
	 ,[mapClientID]
	 ,[mapRecordType]
	 ,[mapActionCode]
	 ,[mapErrorCode]
	 ,[ActionID]
	 ,[LeaveActionID]
	 ,[EventID]
	 ,[PeriodID]
	 ,[MediaID]
	 ,[UserID]
	 ,[EffectiveDate]
	 ,[GeneratedMethodCode]
	 ,[CreateDate]
	 ,[UpdateDate]
	)
	SELECT
	  @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,ACTHST.[ActionID]
	 ,ACTHST.[LeaveActionID]
	 ,ACTHST.[FMLEvent_EventID]
	 ,ACTHST.[FMLEventPeriod_PeriodID]
	 ,ACTHST.[MediaID]
	 ,ACTHST.[UserID]
	 ,ACTHST.[EffectiveDate]
	 ,ACTHST.[GeneratedMethodCode]
	 ,ACTHST.[CreateDate]
	 ,ACTHST.[UpdateDate]


	FROM
	 FMLActionHistory ACTHST
	WHERE
	 ACTHST.mapJobID = @intJobID
	 AND
	 ACTHST.mapJobRunDate=@dteRunDate



	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


/**************************************************************************
  	Move FML data into the DataIOFMLEmployeeAddress table
*************************************************************************/

	SET  @varLogMsg = 'Move FML data into the DataIOFMLEmployeeAddress table'

	INSERT INTO
	 DataIOFMLEmployeeAddress
	(
	[mapJobID]
	,[mapJobRunLogID]
	,[mapDirectionFlag]
	,[mapSystemID]
	,[mapClientID]
	,[mapRecordType]
	,[mapActionCode]
	,[mapErrorCode]
	,[PartyID]
	,[EmployerPartyId]
	,[AddressSequenceID]
	,[RevisionID]
	,[AddressType]
	,[AddressBeginDate]
	,[AddressEndDate]
	,[AddressLine1]
	,[AddressLine2]
	,[AddressLine3]
	,[City]
	,[Country]
	,[PostalCode]
	,[SecondaryJurisdictionCode]
	,[SecondaryJurisdictionCodeType]
	,[DefaultIndicatorCode]
	,[CreateDate]
	,[UpdateDate]


	)

	SELECT  DISTINCT
	 @intJobID
	 ,@intJobRunLogID
	 ,@intDirectionFlag
	 ,@intSystemID
	 ,@intClientID
	 ,NULL
	 ,NULL
	 ,NULL
	 ,AD.[PartyID]
	 ,AD.[EmployerPartyId]
	 ,AD.[AddressSequenceID]
	 ,AD.[RevisionID]
	 ,AD.[AddressType]
	 ,AD.[BeginDate]
	 ,AD.[EndDate]
	 ,AD.[AddressLine1]
	 ,AD.[AddressLine2]
	 ,AD.[AddressLine3]
	 ,AD.[City]
	 ,AD.[Country]
	 ,AD.[PostalCode]
	 ,AD.[SecondaryJurisdictionCode]
	 ,AD.[SecondaryJurisdictionCodeType]
	 ,AD.[DefaultIndicatorCode]
	 ,AD.[CreateDate]
	 ,AD.[UpdateDate]
	FROM
	 FMLEmployeeAddress AD

	WHERE
	 AD.mapJobID = @intJobID  AND AD.mapJobRunDate=@dteRunDate



	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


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
	Move FML data into the DataIOFMLLeaveTreatmentDetails table
	*************************************************************************/
	Set @varLogMsg = 'Move FML data into the DataIOFMLLeaveTreatmentDetails table'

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
		LeaveCertificationID,
		LeaveDocumentationID,
		ReceivedDate,
		LeaveCertificationBeginDate,
		LeaveCertificationEndDate,
		CertificationPeriodTypeCode,
		EpisodeSchedule,
		TreatmentSchedule)
	Select Distinct
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		EmployerPartyID,
		EventID,
		PeriodId,
		LeaveCertificationID,
		LeaveDocumentationID,
		ReceivedDate,
		LeaveCertificationBeginDate,
		LeaveCertificationEndDate,
		CertificationPeriodTypeCode,
		EpisodeSchedule,
		TreatmentSchedule
	From FMLLeaveTreatmentDetails TD
	Where	TD.mapJobID = @intJobID
		And Convert(VarChar,TD.mapJobRunDate,112) = @dteRunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


	/* lsh 3/2/16 - QC 205126 - Removed this update, since it is now being updated on the initial insert
	statement into this table.  */


/**************************************************************************
	Update the Leave Status based on the Protection Status
*************************************************************************/

--SET  @varLogMsg = ' Update the Leave Status based on the Protection Status '


--	UPDATE DataIOFMLLeave
-- 	SET CurrentStatus = ISNULL(Latest.OCIStatus,'Pending')
-- 	FROM DataIOFMLLeave LV
-- 	LEFT JOIN
-- 	(
-- 		SELECT   LPS.EventID AS Eventid, LPS.PeriodID AS PERIOD,OCIStatus AS OCIStatus, row_number() OVER (PARTITION BY LPS.EventID, LPS.PeriodID ORDER BY [Priority]) AS Priority
-- 		FROM DataIOFMLLeaveProtectionStatus LPS
-- 		    INNER JOIN FMLOCIRefLeaveStatus REF ON REF.[FMLLeaveProtectionStatusID] = LPS.ProtectionStatusID
-- 		WHERE LPS.mapJobID    = @intJobID
--        ) AS Latest
--               	ON 	Latest.Priority=1
--        	AND 	LATEST.EventId=LV.EventId
--        	AND 	Latest.PERIOD=LV.PeriodId
--	WHERE LV.mapJobid=@intJobID


--  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


END TRY

BEGIN CATCH


      --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
   *************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


   RAISERROR(@varMessage, 16, 1)

   END CATCH;


go
dba.stagetodbo
go
