CREATE PROCEDURE stage.sp_Sync_Select_mapSSRSReport
(
	@intEmployersID int,   
	@intJobsID int 
)
AS

/*************************************************************************
Purpose :	This Proc will return job-level data for the mapSSRSReport table
Inputs	:	
Returns	:	
Created	:	02/27/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT R.*
FROM mapJobSSRSReportConfig C
	INNER JOIN mapSSRSReport R
		ON C.mapSSRSReportID = R.mapSSRSReportID	
WHERE mapJobID = @intJobsID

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
