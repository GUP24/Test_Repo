CREATE PROCEDURE stage.sp_get_SI_AdHoc_Options_RunDate

AS

/*************************************************************************
Purpose :	Returns All Available RunDates for each Report Type
Inputs	:	
Returns	:	None
Created	:	02/15/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT DISTINCT ReportTypeCode, RunDate
FROM ociReportRequest
ORDER BY ReportTypeCode, RunDate DESC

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
