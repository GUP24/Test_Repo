CREATE PROCEDURE stage.sp_get_TCS_Load_Email_Info
(	
	@intJobID int,
	@intAuditLogID int,
	@varEmailBody varchar(8000) output,
	@varEmailTo varchar(8000) output,
	@varEmailFrom varchar(8000) output,
	@varEmailSubject varchar(8000) output,
	@varEmailServer varchar(255) output,
	@varSendEmail char(1) output
)

AS

/******************************************************************
Purpose :	This Proc will get email information for the TCS Load

Inputs  :   			

Returns :   None

Authors :	Jeremy Gannaway		09/14/2012

History	:	Jeremy Gannaway		01/28/2013
			-Modified to not return NULL values (SSIS can not handle them)

Notes	:

DECLARE @intJobID			int
DECLARE @intAuditLogID		int
DECLARE @varEmailBody		varchar(8000)
DECLARE @varEmailTo			varchar(8000)
DECLARE @varEmailFrom		varchar(8000)
DECLARE @varEmailSubject	varchar(8000)

EXEC sp_get_TCS_Load_Email_Info @intJobID, 
								@intAuditLogID,
								@varEmailBody output,
								@varEmailTo	output,
								@varEmailFrom output,
								@varEmailSubject output

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

SET @varSendEmail = '0'
SET @varEmailTo = ''

BEGIN TRY

/******************************************************************
  Get SendLoadReportEmail setting
*******************************************************************/
SET @varLogMsg = 'Get SendLoadReportEmail setting'

SELECT @varSendEmail = ISNULL(CONVERT(char(1), SendLoadReportEmail), '0'), @varEmailTo = ISNULL(cc.InternalEmailAddress, '')
FROM mapTCSAuditLog al
	INNER JOIN mapTCSCustomerConfig cc
		ON al.TCSCustomerNumber = cc.CustomerNumber
WHERE al.mapAuditLogID = @intAuditLogID

/******************************************************************
  Get Email Body, From, Subject
*******************************************************************/
SET @varLogMsg = 'Get Email Body, From, Subject'

SELECT 
	@varEmailBody = eBody.Content, 
	@varEmailFrom = eFrom.EmailAddress,
	@varEmailSubject = eSub.Content
FROM mapJobsEmailBodySubjectToMappings M
	INNER JOIN mapJobsEmailBody eBody
		ON m.emailBodyID = eBody.emailBodyID
	INNER JOIN mapJobsEmailFrom eFrom
		ON m.emailFromID = eFrom.emailFromID
	INNER JOIN mapJobsEmailSubject eSub
		ON m.emailSubjectID = eSub.emailSubjectID
WHERE M.mapJobsId = @intJobID
	AND M.eeEmailTypesID = 9

/******************************************************************
  Replace Placeholders in Email Body
*******************************************************************/
SET @varLogMsg = 'Replace Placeholders in Email Body'

SELECT @varEmailBody = REPLACE(@varEmailBody, '$RunDate$', CONVERT(varchar, LoadStartTime, 101) + ' ' + CONVERT(varchar, LoadStartTime, 108)) 
FROM mapTCSAuditLog 
WHERE mapAuditLogID = @intAuditLogID
	AND LoadStartTime IS NOT NULL

SELECT @varEmailBody =	REPLACE(@varEmailBody, '$DataDate$',
	CASE 
		WHEN ISDATE(LEFT(ExtractDate, 23)) = 1 
		THEN CONVERT(varchar, CONVERT(DateTime, LEFT(ExtractDate, 23)), 101) + ' ' + CONVERT(varchar, CONVERT(DateTime2, LEFT(ExtractDate, 23)), 108)
		ELSE ExtractDate 
	END)
FROM mapTCSAuditLog 
WHERE mapAuditLogID = @intAuditLogID
	AND ExtractDate IS NOT NULL

SELECT @varEmailBody = REPLACE(@varEmailBody, '$CustomerName$', ISNULL(ISNULL(CC.CustomerName, AL.TCSCustomerName), ''))
FROM mapTCSAuditLog AL
	LEFT JOIN mapTCSCustomerConfig CC
		ON AL.TCSCustomerNumber = CC.CustomerNumber
WHERE mapAuditLogID = @intAuditLogID

SELECT @varEmailBody = REPLACE(@varEmailBody, '$CustomerNumber$', TCSCustomerNumber)
FROM mapTCSAuditLog 
WHERE mapAuditLogID = @intAuditLogID
	AND TCSCustomerNumber IS NOT NULL

CREATE TABLE #tmpRecords ( mapRecordType varchar(2) )
INSERT INTO #tmpRecords
SELECT '02' as c UNION SELECT '03' UNION SELECT '04' UNION SELECT '05' UNION SELECT '06'

SELECT *
INTO #tmp
FROM (	SELECT mapRecordType, LoadReadRecords, LoadWrittenRecords, LoadDeletedRecords
		FROM mapTCSAuditLog AL
			INNER JOIN mapTCSSummaryLog SL
				ON AL.mapAuditLogID = SL.mapAuditLogID
		WHERE AL.mapAuditLogID = @intAuditLogID
		UNION ALL
		SELECT mapRecordType, 0, 0, 0
		FROM #tmpRecords) x

SELECT @varEmailBody = REPLACE(@varEmailBody, '$' + mapRecordType + 'Read$', SUM(LoadReadRecords))
FROM #tmp
WHERE mapRecordType IN (SELECT * FROM #tmpRecords)
GROUP BY mapRecordType

SELECT @varEmailBody = REPLACE(@varEmailBody, '$' + mapRecordType + 'Added$', SUM(LoadWrittenRecords))
FROM #tmp
WHERE mapRecordType IN (SELECT * FROM #tmpRecords)
GROUP BY mapRecordType

SELECT @varEmailBody = REPLACE(@varEmailBody, '$' + mapRecordType + 'Deleted$', SUM(LoadDeletedRecords))
FROM #tmp
WHERE mapRecordType IN (SELECT * FROM #tmpRecords)
GROUP BY mapRecordType

SELECT @varEmailBody = REPLACE(@varEmailBody, '$TotalRead$', SUM(LoadReadRecords))
FROM #tmp
WHERE mapRecordType IN (SELECT * FROM #tmpRecords)

SELECT @varEmailBody = REPLACE(@varEmailBody, '$TotalAdded$', SUM(LoadWrittenRecords))
FROM #tmp
WHERE mapRecordType IN (SELECT * FROM #tmpRecords)

SELECT @varEmailBody = REPLACE(@varEmailBody, '$TotalDeleted$', SUM(LoadDeletedRecords))
FROM #tmp
WHERE mapRecordType IN (SELECT * FROM #tmpRecords)

/******************************************************************
  Replace Placeholders in Email Subject
*******************************************************************/
SET @varLogMsg = 'Replace Placeholders in Email Subject'

SELECT @varEmailSubject = REPLACE(@varEmailSubject, '$CustomerName$', ISNULL(ISNULL(CC.CustomerName, AL.TCSCustomerName), ''))
FROM mapTCSAuditLog AL
	LEFT JOIN mapTCSCustomerConfig CC
		ON AL.TCSCustomerNumber = CC.CustomerNumber
WHERE mapAuditLogID = @intAuditLogID

SELECT @varEmailSubject = REPLACE(@varEmailSubject, '$CustomerNumber$', TCSCustomerNumber)
FROM mapTCSAuditLog 
WHERE mapAuditLogID = @intAuditLogID

DROP TABLE #tmp
DROP TABLE #tmpRecords

/******************************************************************
  Get Email Server
*******************************************************************/
SET @varLogMsg = 'Get Email Server'

SELECT @varEmailServer = ConfigValue
FROM mapJobsSchedulerConfig
WHERE ConfigName = 'SMTPServer_Production'

/******************************************************************
  If Parameters Are NULL set to blank
*******************************************************************/
SET @varLogMsg = 'If Parameters Are NULL set to blank'

IF (@varEmailBody IS NULL)
	SET @varEmailBody = ''

IF (@varEmailTo IS NULL)
	SET @varEmailTo = ''
	
IF (@varEmailFrom IS NULL)
	SET @varEmailFrom = ''
	
IF (@varEmailSubject IS NULL)
	SET @varEmailSubject = ''

IF (@varEmailServer IS NULL)
	SET @varEmailServer = ''
	
IF (@varSendEmail IS NULL)
	SET @varSendEmail = '0'

END TRY
BEGIN CATCH

   --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Step:' + @varLogMsg + ';Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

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
