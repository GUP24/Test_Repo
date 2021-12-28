CREATE PROCEDURE stage.sp_get_ASO_AutoSchedule_Parameters
(
	@intJobID int	
)
AS
/*************************************************************************
Purpose :	Return parameters for the ASO AutoScheduler
Inputs	:	
Returns	:	
Created	:	01/20/2013
History	:	

*************************************************************************/
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intClientID INT
DECLARE @vcRegValue VARCHAR(255)

BEGIN TRY

/*************************************************************************
 Get ClientID
*************************************************************************/
SELECT @intClientID = mapEmployersID
FROM mapJobs
WHERE mapJobsID = @intJobID

/*************************************************************************
 Check ReportingServiceTypes registry key
*************************************************************************/
EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'ReportingServiceTypes',
							@vcRegValue OUTPUT

IF(@vcRegValue IS NULL)
BEGIN
	SET @varMessage = 'The registry key ReportingServiceTypes is not defined or does not exist!'
	RAISERROR(@varMessage, 16, 1)
END

IF(LEN(LTRIM(RTRIM(@vcRegValue))) = 0)
BEGIN
	SET @varMessage = 'The registry key ReportingServiceTypes is not defined!'
	RAISERROR(@varMessage, 16, 1)
END

/*************************************************************************
 Return ReportingServiceTypes
*************************************************************************/
SELECT *
FROM dbo.Split((SELECT Value
				FROM mapJobsRegistry
				WHERE mapJobsID = @intJobID
					AND KeyValue = 'ReportingServiceTypes'), ',')	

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
