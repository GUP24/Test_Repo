CREATE PROCEDURE stage.sp_get_SI_Report_DataHeaderRow
(
	@intJobID int,
	@intDataHeaderRow int = NULL output
)

AS

/*************************************************************************
Purpose :	Returns the data header row of a report
Inputs	:	
Returns	:	
Created	:	05/16/2013
History	:	

*************************************************************************/
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varRegValue		varchar(255)

BEGIN TRY

SELECT @varRegValue = Value
FROM mapJobsRegistry
WHERE mapJobsID = @intJobID
	AND KeyValue = 'SIReportDataHeaderRow'
	
IF (@varRegValue IS NULL OR ISNUMERIC(@varRegValue) = 0)
	SET @intDataHeaderRow = 7
ELSE
	SET @intDataHeaderRow = CONVERT(INT, @varRegValue)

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
