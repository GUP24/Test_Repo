Create Procedure stage.sp_TCS_JobLogic_BostonScientific_CustomReport
	( 
		@intClientID    as int, 
		@intJobID      as int,
		@intSystemID  as int,
		@intJobRunLogID  as int,
		@intTestMode    as int, 
		@intAuditMode    as int, 
		@intTrackChanges as int 
	) 

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for the Boston Scientific Custom FML Report

Inputs  :	ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges

Returns :	None

Authors :	Sean Macklin	06-June-2013

History:	

Notes:		

Example: EXECUTE [sp_TCS_JobLogic_BostonScientific_CustomReport]   22030 ,1666 ,3  ,-1  ,0  ,0  ,1
*******************************************************************/ 
 
DECLARE @intError  int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(500) 
DECLARE @nDetailRecordCount INT
 
DECLARE @vcRegValue VARCHAR(255) 
 
 
DECLARE @dteCurrentDate VARCHAR(10) 
 
DECLARE @dteRunDate    DATETIME 
 
 
 
/* 
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID  int 
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 22035 
 SET  @intJobID    = 1666 
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 1
 SET @intAuditMode  = 0
 SET  @intTrackChanges = 0
*/ 

BEGIN TRY
 
 Set @varSPName = 'sp_TCS_JobLogic_BostonScientific_CustomReport' 
 
 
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
 SET @dteRunDate = GetDate() 
END 
ELSE 
BEGIN 
 SET @dteRunDate= CONVERT(datetime, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
 
SET @dteCurrentDate = CONVERT(varchar(10), @dteRunDate, 10) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
 
/****************************************************************** 
  Create FMLA Report reason 
*******************************************************************/ 
 
SET @varLogMsg = 'Create FMLA Report reason' 
DECLARE @ReportReasonList TABLE 
( 
EventId INT, 
PeriodId INT, 
ReportReason VARCHAR(20), 
Priority INT 
) 
 
INSERT INTO @ReportReasonList 
 
SELECT DISTINCT ACH.EventID,ACH.PeriodID,RefReason.OCIReason,  RefReason.Priority 
FROM [DataIOFMLActionHistory] ACH 
  INNER JOIN FMLOCIRefReportReason RefReason 
  ON ACH.[LeaveActionID] = RefReason.FMLLeaveActionID 
  WHERE ACH.mapJobID=@intJobID AND ACH.PeriodID is not null 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
  Store the Status reason 
*******************************************************************/ 
 
SET @varLogMsg = 'Store the Status reason' 
 
DECLARE @StatusReasonList TABLE 
( 
EventId INT, 
PeriodId INT, 
StatusReason VARCHAR(100), 
ProtectionType VARCHAR(100) 
) 
 
INSERT INTO @StatusReasonList 
SELECT DISTINCT LVE.EventID,LVE.PeriodID,PRTSTRSN.ShortDescription, PRT.ShortDescription 
FROM DataIOFMLLeave LVE 
INNER JOIN DataIOFMLLeaveProtectionStatus LVEPS  ON LVEPS.EventID = LVE.EventID AND LVEPS.PeriodID  =LVE.PeriodID AND LVEPS.ProtectionStatusDescription = LVE.CurrentStatus and LVEPS.mapJobID = @intJobID 
LEFT JOIN DataIOFMLRefLeaveProtectionType PRT ON PRT.ProtectionTypeID = LVEPS.ProtectionTypeID and PRT.mapJobID = @intJobID 
INNER JOIN DataIOFMLRefProtectionStatusReason PRTSTRSN ON PRTSTRSN.ID = LVEPS.ProtectionStatusReasonID and PRTSTRSN.mapJobID = @intJobID 
WHERE LVE.mapJobID=@intJobID 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
/****************************************************************** 
 
Error Closed Leaves which have already been reported for a week 
*********************************************************************/ 
 
 
 
SET @varLogMsg = 'Get Closed Leaves which have already been reported for a week' 
 
DECLARE @ClosedList TABLE 
( 
EventId VARCHAR(30) 
 
) 
INSERT INTO @ClosedList 
 
SELECT DISTINCT 
 KeyField1 
FROM 
 ArchiveDataIOGenericFMLAHistory 
WHERE                                mapJobID=@intJobID 
AND 
 mapRecordType='ClosedLVE' 
AND 
 mapArchiveIsCurrent=1 
AND 
mapArchiveBeginDate < DATEADD(DAY,-7,GETDATE()) 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
  Add the Header Record 
*******************************************************************/ 
 
Set @varLogMsg = 'Header Record Mapping' 
 
INSERT INTO DataIOGenericFMLA 
 ( 
 mapJobID, 
 mapJobRunLogID, 
 mapDirectionFlag, 
 mapSystemID, 
 mapClientID, 
 mapRecordType, 
 KeyField1, 
 KeyField2, 
 KeyField3, 
 Field1, 
 Field2 
 ) 
 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 @intSystemID, 
 @intClientID, 
 'H', 
 'H', 
 'H', 
 'H', 
 'H', 
 REPLACE(CONVERT(varchar(10), GetDate(), 110),'-','') 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
  Add the FML Records 
*******************************************************************/ 
SET @varLogMsg = 'FMLA record Mapping' 
 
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
 [field20] , 
 [Field21], 
 [Field22], 
 [Field23] 
) 
 
 
 
( 
 SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 @intSystemID, 
 @intClientID, 
 'D',
 CAST(LVE.EventID AS VARCHAR) + '-' + CAST(LVE.PeriodID AS VARCHAR),                                                                   ISNULL(LVEIMI.IntermittentAbsenceID,'0'), 
 ISNULL(LVEIMI.IntermittentAbsenceID,'0'), 
 'D', 
 NULL, 
 CAST(REPLACE(STR((LVE.EventID),13),' ','0') AS VARCHAR) + '-' + CAST(LVE.PeriodID AS VARCHAR), 
 STUFF( 
  (SELECT  ( ',' + LST.ReportReason) 
  FROM @ReportReasonList LST 
  WHERE LST.EventID= LVE.EventID AND LST.PeriodId= LVE.PeriodID 
  ORDER BY LST.Priority 
  FOR XML PATH('') 
  ) 
 ,1,1,''), 
 EM.LastName,                                                                 EM.FirstName, 
 CASE 
  WHEN LEN(EM.EmployeeID) = 9 THEN '0' + EM.EmployeeID 
  WHEN LEN(EM.EmployeeID) = 8 THEN '00' + EM.EmployeeID 
  WHEN LEN(EM.EmployeeID) = 7 THEN '000' + EM.EmployeeID 
  WHEN LEN(EM.EmployeeID) = 6 THEN '0000' + EM.EmployeeID 
  WHEN LEN(EM.EmployeeID) = 5 THEN '00000' + EM.EmployeeID 
  WHEN LEN(EM.EmployeeID) = 4 THEN '000000' + EM.EmployeeID 
  WHEN LEN(EM.EmployeeID) = 3 THEN '0000000' + EM.EmployeeID 
  WHEN LEN(EM.EmployeeID) = 2 THEN '00000000' + EM.EmployeeID 
  ELSE EM.EmployeeID 
 END, 
 CASE WHEN EV.RequestDate='3000-12-31' THEN NULL ELSE SUBSTRING(EV.RequestDate, 6, 2) + '/' + Substring(EV.RequestDate, 9, 2) + '/' + Substring(EV.RequestDate, 1, 4) END, 
 RSN.ShortDescription, 
 CASE 
  WHEN lve.PeriodTypeCode = 'INT' THEN 'Intermittent' 
  WHEN lve.PeriodTypeCode = 'RED' THEN 'Reduced' 
  ELSE lve.PeriodTypeCode 
 END, 
 
 CASE 
  WHEN lve.PeriodTypeCode = 'RED' THEN REPLACE(STR(CAST(LVE.HoursPerWeekScheduledOffQuantity as DECIMAL)*100,6),' ','0') 
  ELSE '000000' 
 END, 
 LVECLS.LongDescription, 
 CASE 
  WHEN LVE.BeginDate='3000-12-31' THEN NULL ELSE SUBSTRING(LVE.BeginDate, 6, 2) + '/' + Substring(LVE.BeginDate, 9, 2)+ '/' + Substring(LVE.BeginDate, 1, 4) 
  END, 
 CASE 
  WHEN LVE.EndDate ='3000-12-31' THEN NULL ELSE SUBSTRING(LVE.EndDate, 6, 2) + '/' + Substring(LVE.EndDate, 9, 2)  + '/' + Substring(LVE.EndDate, 1, 4) 
 END, 
 CASE 
 WHEN EV.RTWDate ='3000-12-31' THEN NULL ELSE SUBSTRING(EV.RTWDate, 6, 2) + '/' + Substring(EV.RTWDate, 9, 2) + '/' + Substring(EV.RTWDate, 1, 4) 
 END , 
 CASE 
  WHEN EV.RTWDate IS NULL AND EV.RTWDateTypeCode = 'P' THEN NULL 
  WHEN ev.RTWDateTypeCode = 'P' THEN 'Projected' 
  WHEN ev.RTWDateTypeCode = 'V' THEN'Verified' 
  WHEN ev.RTWDateTypeCode = 'C' THEN 'Confirmed' 
 END, 
LVE.CurrentStatus, 
 STUFF( 
  ( 
  SELECT DISTINCT ( ',' + LST.StatusReason) 
  FROM @StatusReasonList LST 
  WHERE LST.EventID= LVE.EventID AND LST.PeriodId= LVE.PeriodID 
  FOR XML PATH('') 
  ) 
 ,1,1,''), 
 STUFF( 
  ( 
  SELECT DISTINCT ( ',' + LST.ProtectionType) 
  FROM @StatusReasonList LST 
  WHERE LST.EventID= LVE.EventID AND LST.PeriodId= LVE.PeriodID AND LVE.CurrentStatus IN ('Approved','Pending') 
  FOR XML PATH('') 
  ) 
 ,1,1,''), 
 CASE 
  WHEN LVEIMI.BeginDate IS NOT NULL THEN 
   CONVERT(VARCHAR(10),LVEIMI.BeginDate,101) + ',' 
   +  STUFF(SUBSTRING(CONVERT(VARCHAR,LVEIMI.BeginDate,9),13,14),9,4,' ') + '_' 
   +  STUFF(SUBSTRING(CONVERT(VARCHAR,LVEIMI.EndDate,9),13,14),9,4,' ') + ';' 
   + Cast (DateDiff (hh,LVEIMI.BeginDate,LVEIMI.EndDate) As VarChar)
   +  '.' + Left (Cast (DateDiff (mi,LVEIMI.BeginDate,LVEIMI.EndDate) %60 * 10 / 6 As VarChar(2)) + '00',2)
 END, 
 EV.OpenLeaveIndicatorCode   , 
 LVEIMI.BeginDate, 
 CAST(LVE.EventID AS VARCHAR) 
FROM 
 DataIOFMLEvent EV 
 INNER JOIN DataIOFMLLeave LVE    ON EV.EventID = LVE.EventID  AND LVE.mapJobID = @intJobID 
 LEFT JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI     ON LVEIMI.EventID = LVE.EventID AND LVEIMI.PeriodID  =LVE.PeriodID AND LVEIMI.mapJobID = @intJobID AND LVEIMI.BeginDate >= DATEADD(DAY,-365,GETDATE()) 

 
 
 
 
 INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @intJobID 
 LEFT JOIN DataIOFMLRefLeaveClassification LVECLS ON LVECLS.ClassificationID = LVE.ClassificationID and LVECLS.mapJobID = @intJobID 
 LEFT JOIN DataIOFMLRefReasonForLeave RSN ON EV.ReasonForLeaveID = RSN.ID AND RSN.mapJobID = @intJobID 
WHERE 
 EV.mapJobID = @intJobID 
 AND NOT EXISTS (Select EventID FROM @ClosedList WHERE EventID= LVE.EventID) 
 
) 
 
 
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
/****************************************************************** 
  Add the Closed Leaves to keep track of how long we have reported them 
*******************************************************************/ 
SET @varLogMsg = 'FMLA record Mapping' 
 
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
 [KeyField3] 
 
 
) 
 
( 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 @intSystemID,
 @intClientID, 
 'ClosedLVE',
 CAST(EV.EventID AS VARCHAR), 
 CAST(EV.EventID AS VARCHAR), 
 CAST(EV.EventID AS VARCHAR) 
FROM 
 DataIOFMLEvent EV 
WHERE 
 EV.mapJobID = @intJobID 
AND 
 EV.OpenLeaveIndicatorCode ='C' 
 
) 
 
 
 
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
/****************************************************************** 
  Trailer Record Mapping                                                            *******************************************************************/ 
 
Set @varLogMsg = 'Trailer Record Mapping' 
 
SELECT @nDetailRecordCount = Count (*) 
FROM DataIOGenericFMLA
WHERE	mapJobID = @intJobID 
	AND mapErrorCode IS NULL
	AND mapRecordType='D'
	And Convert (VarChar,Cast (Field8 As DateTime),112) >= 20110101

INSERT INTO DataIOGenericFMLA 
 ( 
 mapJobID, 
 mapJobRunLogID, 
 mapDirectionFlag, 
 mapSystemID, 
 mapClientID, 
 mapRecordType, 
 KeyField1, 
 KeyField2, 
 KeyField3, 
 Field1, 
 Field2                                                           ) 
 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 @intSystemID, 
 @intClientID, 
 'T', 
 'T', 
 'T', 
 'T', 
 'T', 
 REPLACE(STR(@nDetailRecordCount,8), ' ','0') 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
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
End 

go
dba.stagetodbo
go
