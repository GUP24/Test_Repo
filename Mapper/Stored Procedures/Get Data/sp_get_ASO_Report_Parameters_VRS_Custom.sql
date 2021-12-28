CREATE PROCEDURE stage.sp_get_ASO_Report_Parameters_VRS_Custom
(
	@intJobID int,
	@intClientID int,
	@dtPeriodBeginDate date = null output,
	@dtPeriodEndDate date = null output,
	@vcPolicies varchar(500) = null output,
	@vcTableName varchar(25) = null output,
	@bitSuppressResults bit = 1
)

AS

/*************************************************************************
Purpose :	Returns parameters for the custom VRS Report
Inputs	:	
Returns	:	None
Created	:	04/07/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	VARCHAR(255)
DECLARE	@varSPName	VARCHAR(50)
DECLARE @vcRegValue VARCHAR(255)
DECLARE @varLogMsg VARCHAR(255)
DECLARE @dtRunDate DATE

BEGIN TRY

SELECT @varSPName = OBJECT_NAME(@@PROCID)

/******************************************************************
  Get Run Date
*******************************************************************/
EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'JobRunDate',
							@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @dtrunDate = GETDATE()
END
ELSE
BEGIN
	SET @dtrunDate = CONVERT(DATE, @vcRegValue)
END

/******************************************************************
  Get Parameters
*******************************************************************/

SELECT @vcPolicies = ISNULL(@vcPolicies + ',', '') + '''' + basPolicyID + ''''
FROM mapJobBASPolicy
WHERE mapJobID = @intJobID

SELECT @dtPeriodEndDate = DATEADD(DAY, -1, CONVERT(DATE, SendDate))
FROM mapJobsSendDate
WHERE TablesID = (SELECT TablesID FROM mapScheduleTables WHERE Description = 'VRS HCC')
	AND CONVERT(DATE, SendDate) = @dtrunDate

SELECT @dtPeriodBeginDate = MAX(CONVERT(DATE, SendDate))
FROM mapJobsSendDate
WHERE TablesID = (SELECT TablesID FROM mapScheduleTables WHERE Description = 'VRS HCC')
	AND CONVERT(DATE, SendDate) < @dtrunDate

UPDATE mapJobsRegistry
SET Value = CONVERT(VARCHAR, @dtPeriodBeginDate),
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp'
WHERE mapJobsID = @intJobID
	AND KeyValue = 'PeriodBeginDate'
	
UPDATE mapJobsRegistry
SET Value = CONVERT(VARCHAR, @dtPeriodEndDate),
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp'
WHERE mapJobsID = @intJobID
	AND KeyValue = 'PeriodEndDate'

SET @vcTableName = 'Job' + CONVERT(VARCHAR, @intJobID)

/******************************************************************
  Check Parameters
*******************************************************************/

IF (@vcPolicies IS NULL)
	RAISERROR('There are no policies defined in mapJobBASPolicy!', 16, 1)

IF (@dtPeriodBeginDate IS NULL OR @dtPeriodEndDate IS NULL)
	RAISERROR('There was an error calculating the reporting period begin date or end date!', 16, 1)

IF (ISNULL(@bitSuppressResults, 0) = 0)
	SELECT 
		 @dtPeriodBeginDate as BatchBeginDate
		,@dtPeriodEndDate as BatchEndDate
		,@vcPolicies as Policies
		,@vcTableName as TableName
		,DATEADD(MONTH, DATEDIFF(MONTH, 0, @dtPeriodEndDate), 0) as ReviewBeginDate
		,DATEADD(DAY, -1, DATEADD(MONTH, DATEDIFF(MONTH, 0, @dtPeriodEndDate) + 1, 0)) as ReviewEndDate


	Set @varLogMsg = 'BatchBeginDate: '	+ Convert (VarChar,@dtPeriodBeginDate,106)
	Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg
	Set @varLogMsg = 'BatchEndDate: '	+ Convert (VarChar,@dtPeriodEndDate,106)
	Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg
	Set @varLogMsg = 'Policies: '	+ Convert (VarChar,@vcPolicies,106)
	Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg
	Set @varLogMsg = 'TableName: '	+ Convert (VarChar,@vcTableName,106)
	Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg
	Set @varLogMsg = 'ReviewBeginDate: '	+ Convert (VarChar,DATEADD(MONTH, DATEDIFF(MONTH, 0, @dtPeriodEndDate), 0),106)
	Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg
	Set @varLogMsg = 'ReviewEndDate: '	+ Convert (VarChar,DATEADD(DAY, -1, DATEADD(MONTH, DATEDIFF(MONTH, 0, @dtPeriodEndDate) + 1, 0)),106)
	Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg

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
