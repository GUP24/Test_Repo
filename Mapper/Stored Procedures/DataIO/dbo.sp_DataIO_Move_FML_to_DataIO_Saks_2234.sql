CREATE PROCEDURE stage.sp_DataIO_Move_FML_to_DataIO_Saks_2234 
       ( 
        @intClientID  int, 
        @intJobID    int, 
        @intSystemID  int, 
        @intDirectionFlag int 
       ) 
 
 
AS 
 
 
/****************************************************************** 
Purpose : This Proc will populate the DataIO table(s) with FLM data 
 
 
Returns :   None 
 
Authors :  G Finn   01/03/2012 
 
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
 
 
 
 
SET @dteReportingPeriodStart =CONVERT(VARCHAR(10), 
 CASE 
 WHEN DATEPART(dw,@dteRunDate) >=6 THEN 
  DATEADD(day,1-DATEPART(dw,@dteRunDate),@dteRunDate) 
 ELSE 
  DATEADD(day,1-DATEPART(dw,@dteRunDate),@dteRunDate) 
 END ,101) 
 
 
 
SET @dteReportingPeriodEnd = DATEADD(DAY,6,@dteReportingPeriodStart) + '23:59:59.000' 
 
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
--AND 
-- EP.BeginDate <= @dteReportingPeriodEnd 
AND 
 EP.[PeriodTypeCode]='FULL' 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
 
/************************************************************************* 
 Move FML data into the DataIOFMLLeaveProtectionStatus table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move FML data into the DataIOFMLLeaveProtectionStatus table' 
 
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
 
 
  /* ************************************************************************* 
  Move FML data into the [DataIOFMLPolicyHolderReportGroup] table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move FML data into the [DataIOFMLPolicyHolderReportGroup] table' 
 
 
INSERT INTO 
 [DataIOFMLPolicyHolderReportGroup] 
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
 ,[ReportGroupId] 
 ,[BeginDate] 
 ,[EndDate] 
 ,[LongName] 
 ,[ShortName] 
 ,[CreateDate] 
 ,[UpdateDate] 
 ,[EmployerPartyID] 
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
 ,RG.[PartyID] 
 ,RG.[ReportGroupId] 
 ,RG.[BeginDate] 
 ,RG.[EndDate] 
 ,RG.[LongName] 
 ,RG.[ShortName] 
 ,RG.[CreateDate] 
 ,RG.[UpdateDate] 
 ,RG.[EmployerPartyID] 
  FROM 
 [FMLPolicyHolderReportGroup] RG 
WHERE 
 RG.mapJobID = @intJobID  AND RG.mapJobRunDate=@dteRunDate 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
 
/************************************************************************** 
  Update the Leave Status based on the Protection Status 
*************************************************************************/ 
 
SET  @varLogMsg = ' Update the Leave Status based on the Protection Status ' 
 
 
 UPDATE DataIOFMLLeave 
 SET CurrentStatus = ISNULL(Latest.OCIStatus,'Pending') 
 FROM DataIOFMLLeave LV 
LEFT JOIN ( 
 SELECT   LPS.EventID AS Eventid, LPS.PeriodID AS PERIOD,OCIStatus AS OCIStatus, row_number() OVER (PARTITION BY LPS.EventID, LPS.PeriodID ORDER BY [Priority]) AS Priority 
     FROM DataIOFMLLeaveProtectionStatus LPS 
     INNER JOIN [FMLOCIRefLeaveStatus] REF ON REF.[FMLLeaveProtectionStatusID] = LPS.ProtectionStatusID 
     WHERE LPS.mapJobID    = @intJobID 
       ) AS Latest 
 
          ON Latest.Priority=1 AND LATEST.EventId=LV.EventId and Latest.PERIOD=LV.PeriodId 
 
   WHERE LV.mapJobid=@intJobID 
 
 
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
SELECT DISTINCT 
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
