CREATE PROCEDURE stage.sp_log_SI_Report_Export_Path
(
	@intJobsQueueID int,
	@varPath varchar(500)
)

AS

/*************************************************************************
Purpose :	Updates mapSIReportAuditLog with the path of the exported report			
Inputs	:	mapJobsQueueID
			Path of exported report
Returns	:	
Created	:	02/17/2013
History	:	

*************************************************************************/
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varParameterValue	varchar(500)

BEGIN TRY

EXEC sp_get_mapQueueParameterValue @intJobsQueueID, 'intSiReportAuditLogID', 1, @varParameterValue output

UPDATE mapSiReportAuditLog
SET FilePath = @varPath
WHERE mapSiReportAuditLogID = @varParameterValue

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
