CREATE PROCEDURE stage.sp_TCS_JobLogic_BD_T02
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

/************************************************************************
Purpose :	This Proc will run job-specific logic for the TCS feed for BD

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges

Returns :	None

Authors :	Jay Buckley				05/25/2011

History	:	Jeremy Gannaway			06/26/2012		QC# 162177
			-Added logic to zero pad the Personnel Number coming in on the 
			 Excel spreadsheet

Notes	:

*************************************************************************/

DECLARE @intError    int
DECLARE @varMessage    varchar(255)
DECLARE @varSPName    varchar(50)

DECLARE @varStoredProc   varchar(200)
DECLARE @varLogMsg    varchar(500)
DECLARE @vcRegValue    varchar(255)
DECLARE @runDate    datetime
/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 20019
 SET  @intJobID    = 1449
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 1
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 0
*/


SET @varStoredProc = 'sp_TCS_JobLogic_BD_T02'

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
 SET @runDate = GetDate()
END
ELSE
BEGIN
 SET @runDate = CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL

IF @@ERROR != 0
 BEGIN
  SET  @intError = 1
  GOTO  ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*****************************************************************************
 Zero-Pad EEID Coming in on Excel Spreadsheet
******************************************************************************/
SET @varLogMsg = 'Zero-Pad EEID Coming in on Excel Spreadsheet'

DECLARE @padLength int

SELECT @padLength = MAX(LEN(LTRIM(RTRIM(EmployeeID))))
FROM DataIOTCSFMLA2
WHERE mapJobID = @intJobID

UPDATE D
SET Field1 = RIGHT(REPLICATE('0', @padLength) + LTRIM(RTRIM(Field1)), @padLength)
FROM DataIOGeneric_5 D
WHERE mapJobID = @intJobID

IF @@ERROR != 0
 BEGIN
  SET  @intError = 1
  GOTO  ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*****************************************************************************
 TCS Mapping - Update FMLA2 to add MGR Name and Email from Excel spreadsheet
******************************************************************************/
SET @varLogMsg = 'TCS Mapping - Update FMLA2 w/MGR Name & Email'

UPDATE FMLA2
SET FMLA2.ManagerEmail = XLSLkup.Field6,
	FMLA2.ManagerLastName = LEFT(Field5, ISNULL(NULLIF(CHARINDEX(',', Field5) - 1, -1), LEN(Field5))),
--	FMLA2.ManagerFirstName = LEFT(Field5, ISNULL(NULLIF(CHARINDEX(',', Field5) - 1, -1), LEN(Field5))),
	FMLA2.ManagerFirstName = SUBSTRING(Field5, CHARINDEX(',', Field5) + 1, LEN(Field5))
FROM DataIOTCSFMLA2 FMLA2
	LEFT OUTER JOIN DataIOGeneric_5 XLSLkup
		ON FMLA2.mapJobID = XLSLkup.mapJobID
		AND FMLA2.EmployeeID = XLSLkup.Field1
WHERE FMLA2.mapJobID = @intJobID

/*****************************************************************************
 TCS Mapping - Update FMLA2 to add MGR Name and Email from Excel spreadsheet
******************************************************************************/

UPDATE FMLA2

SET FMLA2.ManagerEmail = 'Kenneth_Vallespin@bd.com',
 FMLA2.ManagerFirstName = 'Kenneth',
 FMLA2.ManagerLastName = 'Vallespin'

FROM DataIOTCSFMLA2 FMLA2

WHERE FMLA2.mapJobID = @intJobID
 AND (FMLA2.ManagerEmail IS NULL OR LTRIM(RTRIM(FMLA2.ManagerEmail)) = '')


IF @@ERROR != 0
 BEGIN
  SET  @intError = 1
  GOTO  ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
RETURN

ERRORHANDLER:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var
 SELECT @varMessage =
  CASE @intError
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
   ELSE 'General Error at ' + Cast(@intError as varchar)
  END
                       --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

 /*************************************************************************
  Log Error and Conclude Job Logging to mapDataProcessorMonitor
 *************************************************************************/
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0


 RAISERROR(@varMessage, 16, 1)

 RETURN

go
dba.stagetodbo
go
