CREATE PROCEDURE stage.sp_get_SI_Report_Export_Path
(
	@intJobsQueueID int
)

AS

/*************************************************************************
Purpose :	Returns standard export path based on the report configuration
Inputs	:	mapJobsQueueID
Returns	:	
Created	:	02/17/2013
History	:	

*************************************************************************/
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varParameterValue	varchar(500)
DECLARE @varFilePath		varchar(500)

BEGIN TRY

EXEC sp_get_mapQueueParameterValue @intJobsQueueID, 'intSiReportAuditLogID', 1, @varParameterValue output

SELECT @varFilePath = 
	CONVERT(varchar, BASReportID) + '\' + 
	RC.ReportType + '_' +
	ISNULL(RR.UserID + '_', '') +
	CONVERT(varchar, BASReportID) + '_' +
	CONVERT(varchar, AL.mapSiReportAuditLogID) + '_' +
	'(' + CONVERT(varchar, RC.BASRunDate) + ').xls'	
FROM mapSiReportAuditLog AL	
	INNER JOIN mapSiReportConfig RC
		ON AL.mapSiReportConfigID = RC.mapSiReportConfigID
	LEFT JOIN mapSiReportRecipient RR
		ON RC.mapSiReportRecipientID = RR.mapSiReportRecipientID
WHERE AL.mapSiReportAuditLogID = @varParameterValue
	
SELECT @varFilePath

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
