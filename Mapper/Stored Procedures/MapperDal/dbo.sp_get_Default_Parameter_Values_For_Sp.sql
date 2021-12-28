CREATE PROCEDURE stage.sp_get_Default_Parameter_Values_For_Sp
(
	@intJobID int,
	@varSpName varchar(500)
) 
AS

/*************************************************************************
Purpose :	Returns default parameter values for specific sps
Inputs	:	
Returns	:	
Created	:	10/15/2013
History	:	

**************************************************************************
DECLARE @intJobID int = 2395
DECLARE @varSpName varchar(200) = 'sp_br_DataIO_DynamicMapping'

EXEC sp_get_Default_Parameter_Values_For_Sp	@intJobID, @varSpName
*************************************************************************/
DECLARE	@varMessage	varchar(255)

DECLARE @intClientID int = -1
DECLARE @intSystemID int = 1
DECLARE @intJobRunLogID int = -1
DECLARE @intProcessGroupID int = 1
DECLARE @intPrintSQLOnly int = 1

BEGIN TRY

SELECT @intClientID = mapEmployersID
FROM mapJobs
WHERE mapJobsID = @intJobID

SELECT @intJobRunLogID = Value
FROM mapJobsRegistry
WHERE KeyValue = 'CurrentJobRunLogID'
	AND mapJobsID = @intJobID

DECLARE @parmVals TABLE
(
	Name varchar(200),
	Value varchar(30)
)

IF(@varSpName = 'sp_br_DataIO_DynamicMapping')
BEGIN
	INSERT INTO @parmVals
	SELECT '@intClientID'		as Name, CONVERT(varchar, @intClientID) as Value 
	 UNION ALL
	SELECT '@intJobID'			as Name, CONVERT(varchar, @intJobID) as Value
	 UNION ALL
	SELECT '@intSystemID'		as Name, CONVERT(varchar, @intSystemID) as Value
	 UNION ALL
	SELECT '@intJobRunLogID'	as Name, CONVERT(varchar, @intJobRunLogID) as Value
	 UNION ALL
	SELECT '@intProcessGroupID' as Name, CONVERT(varchar, @intProcessGroupID) as Value
	 UNION ALL
	SELECT '@intPrintSQLOnly'	as Name, CONVERT(varchar, @intPrintSQLOnly) as Value
END

SELECT * FROM @parmVals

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
