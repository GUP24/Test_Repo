CREATE PROCEDURE stage.sp_get_SSRS_Report_Config
(
	@intJobID int
)

AS

/*************************************************************************
Purpose :	Returns SSRS Report Config
Inputs	:	
Returns	:	None
Created	:	02/12/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT 
	RC.mapSSRSReportID, 
	ISNULL(RC.ExportPathPrefix,'') as ExportPathPrefix,
	RC.ExportPath, 	
	RC.IsExportPathSql, 
	ISNULL(RC.LogFullExportPathSql,'') as LogFullExportPathSql,
	RF.SSRSRenderFormat, 
	R.ReportPath, 
	RS.ReportServerUrl
FROM mapJobSSRSReportConfig RC
	INNER JOIN mapSSRSRenderFormat RF
		ON RC.mapSSRSRenderFormatID = RF.mapSSRSRenderFormatID
	INNER JOIN mapSSRSReport R
		ON RC.mapSSRSReportID = R.mapSSRSReportID
	INNER JOIN mapSSRSServer RS
		ON RC.mapSSRSServerID = RS.mapSSRSServerID
WHERE RC.mapJobID = @intJobID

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
