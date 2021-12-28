CREATE PROCEDURE stage.sp_TCS_JobLogic_OSRAM_TCS 
      ( 
       @intClientID    as int, 
       @intJobID      as int, 
       @intSystemID  as int, 
       @intJobRunLogID  as int, 
       @intTestMode    as int, 
       @intAuditMode    as int, 
       @intTrackChanges as int 
      ) 
 
 
AS 
 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for the Osram Sylvania STD/FML Report 
 
Inputs  :   ClientID 
   JobID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns :   None 
 
Authors : P Killalea   10/19/2011 
 
History: 
 
Notes: 
 
Example: EXECUTE [sp_TCS_JobLogic_OSRAM_TCS]   22027 ,@intJobID  ,3  ,-1  ,0  ,0  ,1 
*******************************************************************/ 
 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(500) 
 
 
DECLARE @vcRegValue VARCHAR(255) 
 
 
 
 
DECLARE @dteRunDate    DATETIME 
DECLARE @dteReportingPeriodStart    DATETIME 
DECLARE @dteReportingPeriodEnd DATETIME 
 
 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID   int 
 DECLARE @intJobRunLogID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 22027 
 SET  @intJobID    = @intJobID 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
BEGIN TRY 
 
 Set @varSPName = 'sp_TCS_JobLogic_OSRAM_TCS' 
 
 
 
  /****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Get Run Date and determine reporting period' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobRunDate', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
 SET @dteRunDate = GetDate() 
END 
ELSE 
BEGIN 
 SET @dteRunDate= CONVERT(datetime, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
 
SET @dteReportingPeriodEnd =DATEADD(DAY,-1,@dteRunDate) 
SET @dteReportingPeriodStart =DATEADD(DAY,-30,@dteReportingPeriodEnd) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
  Add the FML Event Records 
*******************************************************************/ 
 
 
 SET @varLogMsg = 'Add the FML Event Records  ' 
 
INSERT INTO DataIOGenericFMLA 
 ( 
 [mapJobID], 
 [mapJobRunLogID], 
 [mapDirectionFlag], 
 [mapSystemID], 
 [mapClientID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4], 
 [Field5], 
 [Field6], 
 [Field7], 
 [Field8], 
 [Field9], 
 [Field10], 
 [Field11], 
 [Field12], 
 [Field13], 
 [Field14], 
 [Field15], 
 [Field16], 
 [Field17], 
 [Field18], 
 [Field19], 
 [Field20], 
 [Field21], 
 [Field22], 
 [Field40] 
 
) 
 
(SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 EV.[mapSystemID], 
 @intClientID, 
 'Event_D', 
 EM.TaxPayerID, 
 EV.EventID, 
 EV.EventID, 
 'D', 
 RTRIM(EM.TaxPayerID), 
 CONVERT(VARCHAR(10),CAST(EM.DateOfBirth AS DATETIME),101), 
 EM.Gender, 
 RIGHT('0000000000' + RTRIM(EV.EventID), 10), 
 RIGHT('000000' + RTRIM(EV.ServiceAgreementID), 6), 
 '', 
 RSN.CategoryDescription, 
 CASE EV.ClosedReasonCode 
  WHEN 'HIST' THEN 'HISTORIC' 
  WHEN 'ER' THEN 'SETUP IN ERROR' 
  WHEN 'RTW' THEN 'RETURN TO WORK' 
  WHEN 'OTHER' THEN 'OTHER' 
  WHEN 'CANC' THEN 'EMPLOYEE CANCELLED' 
  WHEN 'DEN' THEN 'DENIAL' 
  WHEN 'EXH' THEN 'EXHAUSTION' 
  WHEN 'TERM' THEN 'EMPLOYEE TERMINATION' 
  WHEN 'ERROR' THEN 'SETUP IN ERROR' 
  WHEN 'DEATH' THEN 'EMPLOYEE''S DEATH' 
  WHEN 'WC' THEN 'WC NO TIME LOST' 
  WHEN 'LTD' THEN 'LEAVE TO LTD' 
  WHEN 'NOINT' THEN 'NO INT TIME REPORTED' 
 END, 
 ISNULL(EV.HoursLast12MonthsQuantity,'0'), 
 CONVERT(VARCHAR(10),CAST(EV.RTWDate AS DATETIME),101), 
 CASE EV.RTWDateTypeCode 
 WHEN 'P' THEN 'PROJECTED' 
 WHEN 'C' THEN 'CONFIRMED' 
 WHEN 'V' THEN 'VERIFIED' 
 END, 
 EV.LeaveApproverName, 
 CONVERT(VARCHAR(10),CAST(EV.LastWorkDate AS DATETIME),101), 
 CONVERT(VARCHAR(10),CAST(EV.BeginDate AS DATETIME),101), 
 CASE EV.OpenLeaveIndicatorCode 
 WHEN 'O' THEN '12/31/3000' 
 ELSE CONVERT(VARCHAR(10),CAST(EV.EndDate AS DATETIME),101) 
 END, 
 REPLACE(CONVERT(VARCHAR(20),EV.IntakeCompleteTimestamp,102),'.','-') +'-'+REPLACE(CONVERT(VARCHAR(20),EV.IntakeCompleteTimestamp,14),':','.')+'000', 
 EV.SicknessAccidentIndicatorCode, 
 CONVERT(VARCHAR(10),CAST(EV.RequestDate AS DATETIME),101), 
 CASE EV.OpenLeaveIndicatorCode 
 WHEN 'C' THEN 'CLOSED' 
 WHEN 'O' THEN 'OPEN' 
 END, 
 EV.ClosedReasonCode, 
 CONVERT(VARCHAR(10),CAST(EV.CreateDate AS DATETIME),101), 
 NULL 
 
FROM 
 
 DataIOFMLEvent EV 
 INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @intJobID 
 LEFT JOIN DataIOFMLRefReasonForLeave RSN  ON EV.ReasonForLeaveID = RSN.ID  AND RSN.mapJobID = @intJobID 
 WHERE 
 EV.mapJobID = @intJobID 
 
) 
 
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
/****************************************************************** 
  Add the FML Event Trailer Records 
*******************************************************************/ 
 
 
 SET @varLogMsg = 'Add the FML Event Trailer Records  ' 
 
INSERT INTO DataIOGenericFMLA 
 ( 
 [mapJobID], 
 [mapJobRunLogID], 
 [mapDirectionFlag], 
 [mapSystemID], 
 [mapClientID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4], 
 [Field5], 
 [Field40] 
 
) 
 
(SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 EV.[mapSystemID], 
 @intClientID, 
 'Event_T', 
 'T', 
 'T', 
 'T', 
 'T', 
 REPLACE(CONVERT(varchar(10), CAST(@dteReportingPeriodStart AS DATETIME),101),'-',''), 
 REPLACE(CONVERT(varchar(10), CAST(@dteReportingPeriodEnd AS DATETIME),101),'-',''), 
 (SELECT RIGHT('000000000000000' + RTRIM((SELECT COUNT(*) FROM DataIOGenericFMLA WHERE mapRecordType = 'Event_D')),15)), 
 NULL, 
 NULL 
 
FROM 
 DataIOFMLEvent EV 
 
 WHERE 
 EV.mapJobID = @intJobID 
 
) 
 
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
/****************************************************************** 
  Add the FML Period Records 
*******************************************************************/ 
 
 
 SET @varLogMsg = 'Add the FML Period Records  ' 
 
INSERT INTO DataIOGenericFMLA 
 ( 
 [mapJobID], 
 [mapJobRunLogID], 
 [mapDirectionFlag], 
 [mapSystemID], 
 [mapClientID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4], 
 [Field5], 
 [Field6], 
 [Field7], 
 [Field8], 
 [Field9], 
 [Field10], 
 [Field11], 
 [Field12], 
 [Field13], 
 [Field40] 
 
) 
 
(SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 EV.[mapSystemID], 
 @intClientID, 
 'Period_D', 
 EM.TaxPayerID, 
 LVE.EventID, 
 LVE.PeriodID, 
 'D', 
 RTRIM(EM.TaxPayerID), 
 RIGHT('0000000000' + RTRIM(LVE.EventID), 10), 
 RIGHT('0000000000' + RTRIM(LVE.PeriodID), 10), 
 CASE LVE.PeriodTypeCode 
 WHEN 'UNK' THEN 'UNK' 
 WHEN 'RED' THEN 'REDUCED' 
 WHEN 'FULL' THEN 'FULL' 
 WHEN 'INT' THEN 'INTERMITTENT' 
 END, 
 CONVERT(VARCHAR(10),CAST(LVE.BeginDate AS DATETIME),101), 
 CONVERT(VARCHAR(10),CAST(LVE.EndDate AS DATETIME),101), 
 RIGHT('0000000000' + RTRIM(CAST(ROUND(EWS.AverageHoursWorkedPerWeekQuantity,0) AS DECIMAL(10,0))), 10), 
 RIGHT('0000000000' + RTRIM(CAST(ISNULL(ROUND(LVE.HoursPerWeekScheduledOffQuantity,0),'0000000000') AS DECIMAL(10,0))), 10), 
 RIGHT('00' + RTRIM(CAST(ROUND(EWS.AverageDaysWorkedPerWeekQuantity,0) AS DECIMAL(10,0))), 2), 
 RIGHT('000' + RTRIM(CAST((EWS.AverageHoursWorkedPerWeekQuantity/EWS.AverageDaysWorkedPerWeekQuantity) AS DECIMAL(10,0))), 3), 
 LVE.CurrentStatus, 
 (SELECT CONVERT(VARCHAR(10),MAX(UpdateDate),101) from DataIOFMLLeaveProtectionStatus where mapjobid=@intJobID and EventID=LVE.EventID and PeriodID=LVE.PeriodID 
 --AND REPLACE(ProtectionStatusDescription,'-NON COUNT','')  = LVE.CurrentStatus 
 ), 
 NULL 
 
FROM 
 
 DataIOFMLEvent EV 
 INNER JOIN DataIOFMLLeave LVE    ON EV.EventID = LVE.EventID  AND LVE.mapJobID = @intJobID 
 INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @intJobID 
 LEFT JOIN DataIOFMLEventWorkSchedule EWS ON EV.EventID = EWS.EventID AND EWS.mapJobID = @intJobID 
 --and ISNULL(EWS.EndDate,'3000-12-31') = '3000-12-31' AND ISNULL(EWS.BeginDate,'3000-12-31') = ISNULL(EV.BeginDate,'3000-12-31') 
 WHERE 
 EV.mapJobID = @intJobID 
 AND 
 LVE.CurrentStatus<>'Cancelled-Error' 
 
) 
 
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
/****************************************************************** 
  Add the FML Period Trailer Records 
*******************************************************************/ 
 
 
 SET @varLogMsg = 'Add the FML Period Trailer Records  ' 
 
INSERT INTO DataIOGenericFMLA 
 ( 
 [mapJobID], 
 [mapJobRunLogID], 
 [mapDirectionFlag], 
 [mapSystemID], 
 [mapClientID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4], 
 [Field5], 
 [Field40] 
 
) 
 
(SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 EV.[mapSystemID], 
 @intClientID, 
 'Period_T', 
 'T', 
 'T', 
 'T', 
 'T', 
 REPLACE(CONVERT(varchar(10), CAST(@dteReportingPeriodStart AS DATETIME),101),'-',''), 
 REPLACE(CONVERT(varchar(10), CAST(@dteReportingPeriodEnd AS DATETIME),101),'-',''), 
 (SELECT RIGHT('000000000000000' + RTRIM((SELECT COUNT(*) FROM DataIOGenericFMLA WHERE mapRecordType = 'Period_D')),15)), 
 NULL, 
 NULL 
 
FROM 
 DataIOFMLEvent EV 
 
 WHERE 
 EV.mapJobID = @intJobID 
 
) 
 
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
/****************************************************************** 
  Add the FML Intermittent Records 
*******************************************************************/ 
 
 
 SET @varLogMsg = 'Add the FML Intermittent Records  ' 
 
INSERT INTO DataIOGenericFMLA 
 ( 
 [mapJobID], 
 [mapJobRunLogID], 
 [mapDirectionFlag], 
 [mapSystemID], 
 [mapClientID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4], 
 [Field5], 
 [Field6], 
 [Field7], 
 [Field8], 
 [Field9], 
 [Field40] 
 
) 
 
(SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 EV.[mapSystemID], 
 @intClientID, 
 'Inter_D', 
 EM.TaxPayerID, 
 LVE.EventID, 
 LVE.PeriodID, 
 'D', 
 RTRIM(EM.TaxPayerID), 
 RIGHT('0000000000' + RTRIM(LVEIMI.EventID), 10), 
 RIGHT('0000000000' + RTRIM(LVEIMI.PeriodID), 10), 
 RIGHT('0000000000' + RTRIM(LVEIMI.IntermittentAbsenceID), 10), 
 LVE.PeriodTypeCode, 
 CONVERT(VARCHAR(10),CAST(LVEIMI.BeginDate AS DATETIME),101), 
 CONVERT(VARCHAR(10),CAST(LVEIMI.EndDate AS DATETIME),101), 
 RIGHT('0000000000' + RTRIM(CAST(ROUND(ISNULL(LVEIMI.HoursAbsentQuantity,0000000000),0) AS INT)), 10), 
 NULL 
 
FROM 
 
 DataIOFMLEvent EV 
 INNER JOIN DataIOFMLLeave LVE    ON EV.EventID = LVE.EventID  AND LVE.mapJobID = @intJobID 
 INNER JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI     ON LVEIMI.EventID = LVE.EventID AND LVEIMI.PeriodID  =LVE.PeriodID AND LVEIMI.mapJobID = @intJobID 
 INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @intJobID 
 WHERE 
 EV.mapJobID = @intJobID 
) 
 
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
/****************************************************************** 
  Add the FML Intermittent Trailer Records 
*******************************************************************/ 
 
 
 SET @varLogMsg = 'Add the FML Intermittent Trailer Records  ' 
 
INSERT INTO DataIOGenericFMLA 
 ( 
 [mapJobID], 
 [mapJobRunLogID], 
 [mapDirectionFlag], 
 [mapSystemID], 
 [mapClientID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4], 
 [Field5], 
 [Field40] 
 
) 
 
(SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 EV.[mapSystemID], 
 @intClientID, 
 'Inter_T', 
 'T', 
 'T', 
 'T', 
 'T', 
 REPLACE(CONVERT(varchar(10), CAST(@dteReportingPeriodStart AS DATETIME),101),'-',''), 
 REPLACE(CONVERT(varchar(10), CAST(@dteReportingPeriodEnd AS DATETIME),101),'-',''), 
 (select RIGHT('000000000000000' + RTRIM((SELECT COUNT(*) FROM DataIOGenericFMLA WHERE mapRecordType = 'Inter_D')),15)), 
 NULL, 
 NULL 
 
FROM 
 DataIOFMLEvent EV 
 
WHERE 
 EV.mapJobID = @intJobID 
 
) 
 
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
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
