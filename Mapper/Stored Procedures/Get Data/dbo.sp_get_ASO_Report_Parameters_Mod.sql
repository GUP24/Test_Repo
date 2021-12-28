CREATE PROCEDURE stage.sp_get_ASO_Report_Parameters_Mod
(
	@intJobID int,
	@intClientID int
)

AS

/*************************************************************************
Purpose :	Returns parameters
Inputs	:	
Returns	:	
Created	:	04/25/2013
History	:	

*************************************************************************/

SET FMTONLY OFF;

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varSql			varchar(8000)

DECLARE @ClientName	varchar(255)
DECLARE @Policy		varchar(25)
DECLARE @BeginDate	datetime
DECLARE @EndDate	datetime
DECLARE @TableName	varchar(25)
DECLARE @PayGroup	varchar(255)
DECLARE @SSNDisplay	varchar(15)

BEGIN TRY

SELECT @PayGroup = REPLACE(Value,'''','')
FROM mapJobsRegistry
WHERE mapJobsID = @intJobID
	AND KeyValue = 'PayGroup'

SELECT @SSNDisplay = CASE WHEN Value = '0' THEN 'Partial' ELSE 'None' END
FROM mapJobsRegistry
WHERE mapJobsID = @intJobID
	AND KeyValue = 'HideSSN'

EXEC sp_get_ASO_Report_Parameters	@intJobID,
									@intClientID,
									@ClientName output,
									@Policy output,
									@BeginDate output,
									@EndDate output,
									@TableName output

SELECT
	@ClientName as ClientName,
	@Policy as Policy,
	@PayGroup as PayGroup,
	CONVERT(varchar, @BeginDate, 101) as BeginDate,
	CONVERT(varchar, @EndDate, 101) as EndDate,
	@TableName as TableName,
	@SSNDisplay as SSNDisplay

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
