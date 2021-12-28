CREATE PROCEDURE stage.sp_DataIO_Move_FML_to_DataIO_VCU 
       ( 
        @intClientID  int, 
        @intJobID    int, 
        @intSystemID  int, 
        @intDirectionFlag int 
       ) 
 
 
AS 
 
 
/****************************************************************** 
Purpose : This Proc will populate the DataIO table(s) with FLM data 
 
Table(s): 
 
DataIOFMLEvent 
DataIOFMLLeave 
DataIOFMLLeaveIntermittentAbsence 
DataIOFMLEmployee 
DataIOFMLEmployeeAddress 
DataIOFMLRefReasonForLeave 
DataIOFMLLeaveProtectionStatus 
DataIOFMLRefLeaveProtectionType 
DataIOFMLRefProtectionStatusReason 
DataIOFMLEventWorkSchedule 
DataIOFMLRefLeaveClassification 
DataIOFMLActionHistory 
 
Returns :   None 
 
Authors :  P Killalea   12/April/2012 
 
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
DECLARE @vcRegValue   varchar(255) 
 
 
DECLARE @dteCurrentDate VARCHAR(10) 
 
DECLARE @dteRunDate    DATETIME 
DECLARE @dteReportingPeriodStart    DATETIME 
DECLARE @dteReportingPeriodEnd DATETIME 
 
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
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
  Get Pay Periods 
*******************************************************************/ 
 
 
SET @dteReportingPeriodEnd =DATEADD(DAY,-2,@dteRunDate) 
SET @dteReportingPeriodEnd = @dteReportingPeriodEnd+ '23:59:59.000' 
 
 
 
/****************************************************************** 
  Get JobRunLogID 
*******************************************************************/ 
 SET @varLogMsg = 'Get JobRunLogID' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'CurrentJobRunLogID', 
       @vcRegValue OUTPUT 
 
SET  @intJobRunLogID = @vcRegValue 
 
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
 ,[CreateUserID] 
 ,[UpdateUserID] 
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
 ,EV.[CreateUserID] 
 ,EV.[UpdateUserID] 
 ,EV.[CreateDate] 
 ,EV.[UpdateDate] 
FROM 
 [FMLEvent] EV 
WHERE 
 EV.mapJobID = @intJobID 
AND 
 EV.mapJobRunDate=@dteRunDate 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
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
 ,[CancelledIndicatorCode] 
 ,[HoursPerWeekScheduledOffQuantity] 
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
 ,EP.[PeriodID] 
 ,EP.[PhaseID] 
 ,EP.FMLRefLeavePeriodClassification_ClassificationID 
 ,EP.[WorkScheduleID] 
 ,EP.[FMLEvent_EventID] 
 ,EP.[BeginDate] 
 ,EP.[EndDate] 
 ,EP.[RequestDate] 
 ,EP.[PeriodTypeCode] 
 ,EP.[CancelledIndicatorCode] 
 ,EP.[HoursPerWeekScheduledOffQuantity] 
 ,EP.[CreateDate] 
 ,EP.[UpdateDate] 
FROM 
 [FMLEventLeavePeriod] EP 
WHERE 
 EP.mapJobID = @intJobID 
AND 
 EP.mapJobRunDate=@dteRunDate 
AND 
 EP.BeginDate <= @dteReportingPeriodEnd 
 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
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
 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
 /* ************************************************************************* 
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
 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
/************************************************************************* 
 Move FML data into the DataIOFMLRefLeavePeriodClassification table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move FML data into the DataIOFMLRefLeavePeriodClassification table' 
 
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
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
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
 From FMLEventLeavePeriodProtectionStatus EPPS 
 Where EPPS.mapJobID = @intJobID 
  And Convert(VarChar,EPPS.mapJobRunDate,112) = @dteRunDate 
 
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
 ,[UpdateDate]                            ) 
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
INNER JOIN ( 
SELECT   [FMLEvent_EventID]  AS Eventid, WorkScheduleID,row_number() OVER (PARTITION BY FMLEvent_EventID ORDER BY BeginDate DESC) AS Priority 
     FROM FMLEventWorkSchedule 
     WHERE mapJobID    = @intJobID 
     AND mapJobRunDate=@dteRunDate 
          ) AS LatestWS 
 
          ON LatestWS.Priority=1 AND LatestWS.EventId=EWS.[FMLEvent_EventID] AND LatestWS.WorkScheduleID= EWS.WorkScheduleID 
 
 
 
 
 
 
WHERE 
 EWS.mapJobID = @intJobID 
AND 
 EWS.mapJobRunDate=@dteRunDate 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
/************************************************************************* 
 Move FML data into the DataIOFMLRefLeaveClassification table 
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
 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
/************************************************************************** 
  Update the Leave Status based on the Protection Status 
*************************************************************************/ 
 
SET  @varLogMsg = ' Update the Leave Status based on the Protection Status ' 
 
 
 UPDATE DataIOFMLLeave 
 SET CurrentStatus = ISNULL(Latest.OCIStatus,'Pending') 
FROM DataIOFMLLeave LV 
INNER JOIN ( 
SELECT   LPS.EventID AS Eventid, LPS.PeriodID AS PERIOD,OCIStatus AS OCIStatus, row_number() OVER (PARTITION BY LPS.EventID, LPS.PeriodID ORDER BY [Priority]) AS Priority 
     FROM DataIOFMLLeaveProtectionStatus LPS 
     INNER JOIN [FMLOCIRefLeaveStatus] REF ON REF.[FMLLeaveProtectionStatusID] = LPS.ProtectionStatusID 
     WHERE LPS.mapJobID    = @intJobID 
          ) AS Latest 
 
          ON Latest.Priority=1 AND LATEST.EventId=LV.EventId and Latest.PERIOD=LV.PeriodId 
 
   WHERE LV.mapJobid=@intJobID 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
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
