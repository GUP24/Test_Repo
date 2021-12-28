CREATE PROCEDURE stage.sp_get_ASO_Report_Period_Length
(
	@intJobID int,
	@intClientID int		
)

AS

--SET FMTONLY OFF;
--SET NOCOUNT ON;

/******************************************************************
Purpose :	This Proc will update the PeriodLength job registry key			

Inputs  :   			

Returns :   None

Authors :	Jeremy Gannaway		04/25/2013

History:
	
Notes:

DECLARE @intJobID			int
DECLARE @intClientID		int

EXEC sp_get_ASO_Report_Period_Length @intJobID, @intClientID

*******************************************************************/

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varSql			varchar(8000)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

DECLARE @ClientName			varchar(255)
DECLARE @Policy				varchar(25)
DECLARE @BeginDate			datetime
DECLARE @EndDate			datetime
DECLARE @intPeriodFrequency	int

BEGIN TRY

/******************************************************************
  Get JobRunLogID
*******************************************************************/
EXEC	sp_mapGetDBRegValue @intClientID,
							@intJobID,
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

/******************************************************************
  Get PeriodFrequency
*******************************************************************/
EXEC	sp_mapGetDBRegValue @intClientID,
							@intJobID,
							'PeriodFrequency',
							@vcRegValue OUTPUT

IF(@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)
	SET @intPeriodFrequency = -1
ELSE							
	SET	@intPeriodFrequency	= CONVERT(int, @vcRegValue)

/******************************************************************
  Get Report Parameters
*******************************************************************/
EXEC sp_get_ASO_Report_Parameters	@intJobID,
									@intClientID,
									@ClientName output,
									@Policy output,
									@BeginDate output,
									@EndDate output

/******************************************************************
  Update PeriodLength
*******************************************************************/
DECLARE @lastDayOfMonth DATETIME
DECLARE @lastDayNextMonth DATETIME
DECLARE @NextEndDate DATETIME

IF (@intPeriodFrequency = 3) --Weekly
BEGIN
	UPDATE Reg
	SET Value = '7',
		DataChangeDate = GetDate(),
		AuditLogonID = 'sp_get_ASO_Report_Period_Length'
	FROM mapJobsRegistry Reg
	WHERE mapJobsID = @intJobID
		AND KeyValue = 'PeriodLength'
END
IF (@intPeriodFrequency = 4) --BiWeekly
BEGIN
	UPDATE Reg
	SET Value = '14',
		DataChangeDate = GetDate(),
		AuditLogonID = 'sp_get_ASO_Report_Period_Length'
	FROM mapJobsRegistry Reg
	WHERE mapJobsID = @intJobID
		AND KeyValue = 'PeriodLength'
END
IF (@intPeriodFrequency = 5) --Monthly
BEGIN
	UPDATE Reg
	SET Value = CASE 
			WHEN CONVERT(DATE, DATEADD(s, -1, DATEADD(MONTH, DATEDIFF(MONTH, 0, @EndDate) + 1,0))) = CONVERT(DATE, @EndDate)
			THEN DATEPART(dd, @EndDate)
			ELSE DATEPART(dd, DATEADD(ms, -3, DATEADD(MONTH, DATEDIFF(MONTH, 0, @EndDate),0)))
		END,
		DataChangeDate = GetDate(),
		AuditLogonID = 'sp_get_ASO_Report_Period_Length'
	FROM mapJobsRegistry Reg
	WHERE mapJobsID = @intJobID
		AND KeyValue = 'PeriodLength'
END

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
